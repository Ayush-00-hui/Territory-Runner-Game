"""
Multi-Task Spatio-Temporal GPS Transformer (PyTorch CUDA / BF16)
Territory Runner ML Engine - Optimized for RTX 5070 Laptop GPU

Trains a ~5.2M-parameter 6-layer Pre-Norm Transformer Encoder across 3 tasks on
311,383+ GPS trajectory windows:
  1. Anti-Spoof / Anomaly Detection (is_anomaly)
  2. Transport Mode Classification (transport_mode)
  3. Masked Trajectory Reconstruction / Denoising (GPS kinematics)
"""

from __future__ import annotations

import argparse
import os
import time
from pathlib import Path

import numpy as np
import pandas as pd
import torch
import torch.nn as nn
import torch.nn.functional as F
from torch.utils.data import DataLoader, Dataset


class TrajectoryDataset(Dataset):
    def __init__(
        self,
        sequences: np.ndarray,
        anomalies: np.ndarray,
        modes: np.ndarray,
        mean: np.ndarray,
        std: np.ndarray,
    ) -> None:
        self.sequences = sequences
        self.anomalies = anomalies.astype(np.float32)
        self.modes = modes.astype(np.int64)
        self.mean = mean.astype(np.float32)
        self.std = std.astype(np.float32)

    def __len__(self) -> int:
        return len(self.sequences)

    def __getitem__(self, idx: int):
        x = (self.sequences[idx] - self.mean) / self.std
        return (
            torch.from_numpy(x),
            torch.tensor(self.anomalies[idx], dtype=torch.float32),
            torch.tensor(self.modes[idx], dtype=torch.long),
        )


class MultiTaskGPSTransformer(nn.Module):
    def __init__(
        self,
        in_channels: int = 5,
        seq_len: int = 29,
        d_model: int = 256,
        nhead: int = 8,
        num_layers: int = 6,
        dim_feedforward: int = 1024,
        num_modes: int = 4,
        dropout: float = 0.15,
    ) -> None:
        super().__init__()
        self.stem = nn.Sequential(
            nn.Conv1d(in_channels, d_model // 2, kernel_size=3, padding=1),
            nn.GELU(),
            nn.Conv1d(d_model // 2, d_model, kernel_size=3, padding=1),
            nn.GELU(),
        )
        self.cls_token = nn.Parameter(torch.randn(1, 1, d_model) * 0.02)
        self.pos_embed = nn.Parameter(torch.randn(1, seq_len + 1, d_model) * 0.02)
        self.in_norm = nn.LayerNorm(d_model)

        encoder_layer = nn.TransformerEncoderLayer(
            d_model=d_model,
            nhead=nhead,
            dim_feedforward=dim_feedforward,
            dropout=dropout,
            activation="gelu",
            batch_first=True,
            norm_first=True,
        )
        self.encoder = nn.TransformerEncoder(encoder_layer, num_layers=num_layers)
        self.out_norm = nn.LayerNorm(d_model)

        self.anomaly_head = nn.Sequential(
            nn.Linear(d_model, 128),
            nn.GELU(),
            nn.Dropout(dropout),
            nn.Linear(128, 1),
        )
        self.mode_head = nn.Sequential(
            nn.Linear(d_model, 128),
            nn.GELU(),
            nn.Dropout(dropout),
            nn.Linear(128, num_modes),
        )
        self.denoise_head = nn.Linear(d_model, in_channels)

    def forward(self, x: torch.Tensor):
        # x: [B, T, C]
        h = self.stem(x.transpose(1, 2)).transpose(1, 2)  # [B, T, D]
        bsz = h.size(0)
        cls = self.cls_token.expand(bsz, -1, -1)
        tokens = torch.cat([cls, h], dim=1) + self.pos_embed
        tokens = self.in_norm(tokens)
        encoded = self.out_norm(self.encoder(tokens))

        cls_repr = encoded[:, 0, :]
        seq_repr = encoded[:, 1:, :]

        anomaly_logit = self.anomaly_head(cls_repr).squeeze(-1)
        mode_logits = self.mode_head(cls_repr)
        recon = self.denoise_head(seq_repr)
        return anomaly_logit, mode_logits, recon


def build_splits(df: pd.DataFrame, val_frac: float = 0.12):
    users = df["user_id"].astype(str).unique()
    rng = np.random.default_rng(42)
    rng.shuffle(users)
    split_idx = max(1, int(len(users) * (1.0 - val_frac)))
    train_users = set(users[:split_idx])
    is_train = df["user_id"].astype(str).isin(train_users).to_numpy()
    return is_train, ~is_train


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Train Multi-Task Spatio-Temporal GPS Transformer on RTX GPU."
    )
    parser.add_argument("--epochs", type=int, default=20)
    parser.add_argument("--batch-size", type=int, default=512)
    parser.add_argument("--lr", type=float, default=3e-4)
    parser.add_argument("--layers", type=int, default=6)
    parser.add_argument("--d-model", type=int, default=256)
    parser.add_argument("--num-workers", type=int, default=0)
    args = parser.parse_args()

    root = Path(__file__).resolve().parents[1]
    seq_path = root / "data" / "sequences_clean.npy"
    feat_path = root / "data" / "features_clean.parquet"
    ckpt_path = root / "models" / "gps_transformer_best.pt"

    print(f"Loading dataset from {seq_path} and {feat_path} ...", flush=True)
    sequences = np.load(seq_path, mmap_mode="r")
    df = pd.read_parquet(feat_path, columns=["user_id", "transport_mode", "is_anomaly"])

    mode_categories = sorted(df["transport_mode"].astype(str).unique().tolist())
    mode_to_id = {m: i for i, m in enumerate(mode_categories)}
    modes = df["transport_mode"].astype(str).map(mode_to_id).to_numpy()
    anomalies = df["is_anomaly"].to_numpy()

    train_mask, val_mask = build_splits(df)
    train_seq = np.array(sequences[train_mask], dtype=np.float32)
    val_seq = np.array(sequences[val_mask], dtype=np.float32)

    # Robust channel normalization computed on training split only
    mean = train_seq.mean(axis=(0, 1), keepdims=False)
    std = np.clip(train_seq.std(axis=(0, 1), keepdims=False), 1e-4, None)

    train_ds = TrajectoryDataset(
        train_seq, anomalies[train_mask], modes[train_mask], mean, std
    )
    val_ds = TrajectoryDataset(
        val_seq, anomalies[val_mask], modes[val_mask], mean, std
    )

    train_loader = DataLoader(
        train_ds,
        batch_size=args.batch_size,
        shuffle=True,
        num_workers=args.num_workers,
        pin_memory=torch.cuda.is_available(),
    )
    val_loader = DataLoader(
        val_ds,
        batch_size=args.batch_size,
        shuffle=False,
        num_workers=args.num_workers,
        pin_memory=torch.cuda.is_available(),
    )

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    use_bf16 = torch.cuda.is_available() and torch.cuda.is_bf16_supported()
    amp_dtype = torch.bfloat16 if use_bf16 else torch.float16

    model = MultiTaskGPSTransformer(
        in_channels=sequences.shape[2],
        seq_len=sequences.shape[1],
        d_model=args.d_model,
        num_layers=args.layers,
        num_modes=len(mode_categories),
    ).to(device)

    param_count = sum(p.numel() for p in model.parameters())
    print(
        f"Device: {device}"
        + (f" ({torch.cuda.get_device_name(0)})" if torch.cuda.is_available() else "")
        + f" | Params: {param_count:,} | AMP: {amp_dtype if torch.cuda.is_available() else 'fp32'}",
        flush=True,
    )
    print(
        f"Train windows: {len(train_ds):,} | Val windows: {len(val_ds):,} | Modes: {mode_categories}",
        flush=True,
    )

    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=1e-2)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(
        optimizer, T_max=args.epochs
    )
    scaler = torch.amp.GradScaler("cuda", enabled=(torch.cuda.is_available() and not use_bf16))

    best_val_acc = 0.0
    for epoch in range(1, args.epochs + 1):
        model.train()
        t0 = time.perf_counter()
        total_loss = 0.0
        total_batches = 0

        for step, (x, y_anom, y_mode) in enumerate(train_loader, start=1):
            x = x.to(device, non_blocking=True)
            y_anom = y_anom.to(device, non_blocking=True)
            y_mode = y_mode.to(device, non_blocking=True)

            # Mask 15% of time steps for self-supervised GPS denoising
            mask = torch.rand(x.shape[0], x.shape[1], 1, device=device) < 0.15
            x_masked = torch.where(mask, torch.zeros_like(x), x)

            optimizer.zero_grad(set_to_none=True)
            with torch.amp.autocast("cuda", enabled=torch.cuda.is_available(), dtype=amp_dtype):
                anom_logit, mode_logits, recon = model(x_masked)
                loss_anom = F.binary_cross_entropy_with_logits(anom_logit, y_anom)
                loss_mode = F.cross_entropy(mode_logits, y_mode)
                loss_denoise = F.smooth_l1_loss(recon[mask.expand_as(recon)], x[mask.expand_as(x)])
                loss = loss_anom + 0.6 * loss_mode + 0.3 * loss_denoise

            scaler.scale(loss).backward()
            scaler.unscale_(optimizer)
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            scaler.step(optimizer)
            scaler.update()

            total_loss += loss.item()
            total_batches += 1

            if step % 120 == 0 or step == len(train_loader):
                print(
                    f"  Epoch {epoch:02d}/{args.epochs:02d} [{step:03d}/{len(train_loader):03d}] "
                    f"loss={total_loss / total_batches:.4f}",
                    end="\r",
                    flush=True,
                )

        scheduler.step()

        # Validation pass
        model.eval()
        val_anom_correct = 0
        val_mode_correct = 0
        val_total = 0
        val_loss = 0.0
        with torch.no_grad():
            for x, y_anom, y_mode in val_loader:
                x = x.to(device, non_blocking=True)
                y_anom = y_anom.to(device, non_blocking=True)
                y_mode = y_mode.to(device, non_blocking=True)
                with torch.amp.autocast("cuda", enabled=torch.cuda.is_available(), dtype=amp_dtype):
                    anom_logit, mode_logits, _ = model(x)
                    loss_anom = F.binary_cross_entropy_with_logits(anom_logit, y_anom)
                    loss_mode = F.cross_entropy(mode_logits, y_mode)
                    val_loss += (loss_anom + 0.6 * loss_mode).item()

                anom_pred = (torch.sigmoid(anom_logit) >= 0.5).float()
                val_anom_correct += (anom_pred == y_anom).sum().item()
                val_mode_correct += (mode_logits.argmax(dim=-1) == y_mode).sum().item()
                val_total += x.size(0)

        elapsed = time.perf_counter() - t0
        throughput = len(train_ds) / max(elapsed, 1e-4)
        anom_acc = 100.0 * val_anom_correct / max(1, val_total)
        mode_acc = 100.0 * val_mode_correct / max(1, val_total)
        vram_mb = (
            torch.cuda.max_memory_allocated(device) / (1024 * 1024)
            if torch.cuda.is_available()
            else 0.0
        )

        saved_tag = ""
        if anom_acc > best_val_acc:
            best_val_acc = anom_acc
            torch.save(
                {
                    "model_state_dict": model.state_dict(),
                    "mean": mean,
                    "std": std,
                    "mode_categories": mode_categories,
                    "val_anom_acc": anom_acc,
                    "val_mode_acc": mode_acc,
                },
                ckpt_path,
            )
            saved_tag = " [SAVED BEST]"

        print(
            f"Epoch {epoch:02d}/{args.epochs:02d} | "
            f"train_loss={total_loss / max(1, total_batches):.4f} | "
            f"val_loss={val_loss / max(1, len(val_loader)):.4f} | "
            f"anom_acc={anom_acc:.2f}% | mode_acc={mode_acc:.2f}% | "
            f"{throughput:,.0f} seq/s | VRAM={vram_mb:.0f} MB | {elapsed:.1f}s{saved_tag}",
            flush=True,
        )

    print(
        f"\nTraining complete! Best validation anomaly accuracy: {best_val_acc:.2f}% -> {ckpt_path}",
        flush=True,
    )


if __name__ == "__main__":
    main()
