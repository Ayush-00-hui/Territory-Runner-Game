"""
Evaluate and export the trained Multi-Task Spatio-Temporal GPS Transformer.
Computes user-disjoint validation metrics (ROC-AUC, PR-AUC, F1, FPR, mode accuracy)
and exports an inference-ready ONNX (+ TorchScript) model with embedded normalization.
"""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
import pandas as pd
import torch
import torch.nn as nn
from sklearn.metrics import average_precision_score, f1_score, roc_auc_score
from torch.utils.data import DataLoader

from train_gps_transformer import (
    MultiTaskGPSTransformer,
    TrajectoryDataset,
    build_splits,
)


class InferenceGPSTransformer(nn.Module):
    """Wraps MultiTaskGPSTransformer with embedded channel normalization and probabilities."""

    def __init__(
        self,
        backbone: MultiTaskGPSTransformer,
        mean: np.ndarray,
        std: np.ndarray,
    ) -> None:
        super().__init__()
        self.backbone = backbone
        self.register_buffer(
            "mean", torch.tensor(mean, dtype=torch.float32).view(1, 1, -1)
        )
        self.register_buffer(
            "std", torch.tensor(std, dtype=torch.float32).view(1, 1, -1)
        )

    def forward(self, raw_seq: torch.Tensor):
        normed = (raw_seq - self.mean) / self.std
        anom_logit, mode_logits, recon_normed = self.backbone(normed)
        anom_prob = torch.sigmoid(anom_logit)
        mode_probs = torch.softmax(mode_logits, dim=-1)
        denoised_seq = recon_normed * self.std + self.mean
        return anom_prob, mode_probs, denoised_seq


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    ckpt_path = root / "models" / "gps_transformer_best.pt"
    onnx_path = root / "models" / "gps_transformer.onnx"
    ts_path = root / "models" / "gps_transformer_scripted.pt"
    report_path = root / "reports" / "gps_transformer_eval.json"

    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=False)
    mean = ckpt["mean"]
    std = ckpt["std"]
    mode_categories = ckpt["mode_categories"]

    sequences = np.load(root / "data" / "sequences_clean.npy", mmap_mode="r")
    df = pd.read_parquet(
        root / "data" / "features_clean.parquet",
        columns=["user_id", "transport_mode", "is_anomaly"],
    )
    mode_to_id = {m: i for i, m in enumerate(mode_categories)}
    modes = df["transport_mode"].astype(str).map(mode_to_id).to_numpy()
    anomalies = df["is_anomaly"].to_numpy()

    _, val_mask = build_splits(df)
    val_seq = np.array(sequences[val_mask], dtype=np.float32)
    val_anom = anomalies[val_mask]
    val_mode = modes[val_mask]

    val_ds = TrajectoryDataset(val_seq, val_anom, val_mode, mean, std)
    val_loader = DataLoader(val_ds, batch_size=512, shuffle=False)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    backbone = MultiTaskGPSTransformer(
        in_channels=sequences.shape[2],
        seq_len=sequences.shape[1],
        num_modes=len(mode_categories),
    )
    backbone.load_state_dict(ckpt["model_state_dict"])
    backbone.to(device).eval()

    anom_probs = []
    mode_preds = []
    with torch.no_grad():
        for x, _, _ in val_loader:
            x = x.to(device)
            a_logit, m_logits, _ = backbone(x)
            anom_probs.append(torch.sigmoid(a_logit).cpu().numpy())
            mode_preds.append(m_logits.argmax(dim=-1).cpu().numpy())

    y_prob = np.concatenate(anom_probs)
    y_pred = (y_prob >= 0.5).astype(int)
    m_pred = np.concatenate(mode_preds)

    roc_auc = float(roc_auc_score(val_anom, y_prob))
    pr_auc = float(average_precision_score(val_anom, y_prob))
    f1 = float(f1_score(val_anom, y_pred))
    acc = float((y_pred == val_anom).mean())
    neg_mask = val_anom == 0
    fpr = float((y_pred[neg_mask] == 1).mean()) if neg_mask.any() else 0.0
    mode_acc = float((m_pred == val_mode).mean())

    metrics = {
        "val_windows": int(len(val_anom)),
        "roc_auc": round(roc_auc, 4),
        "pr_auc": round(pr_auc, 4),
        "f1_score": round(f1, 4),
        "anomaly_accuracy": round(acc, 4),
        "false_positive_rate": round(fpr, 4),
        "mode_accuracy": round(mode_acc, 4),
        "mode_categories": mode_categories,
    }
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(metrics, indent=2), encoding="utf-8")
    print("Evaluation metrics:", json.dumps(metrics, indent=2), flush=True)

    # Export inference-ready wrapper
    wrapper = InferenceGPSTransformer(backbone.cpu().eval(), mean, std).eval()
    dummy = torch.randn(1, sequences.shape[1], sequences.shape[2], dtype=torch.float32)

    with torch.no_grad():
        scripted = torch.jit.trace(wrapper, dummy, check_trace=False)
    scripted.save(str(ts_path))
    print(f"Saved TorchScript model -> {ts_path}", flush=True)

    try:
        torch.onnx.export(
            wrapper,
            dummy,
            str(onnx_path),
            input_names=["raw_sequence"],
            output_names=["anomaly_prob", "mode_probs", "denoised_sequence"],
            dynamic_axes={
                "raw_sequence": {0: "batch"},
                "anomaly_prob": {0: "batch"},
                "mode_probs": {0: "batch"},
                "denoised_sequence": {0: "batch"},
            },
            opset_version=17,
        )
        print(f"Saved ONNX model -> {onnx_path} ({onnx_path.stat().st_size / (1024*1024):.2f} MB)", flush=True)
    except Exception as exc:
        print(f"ONNX export skipped ({exc}); TorchScript export succeeded.", flush=True)


if __name__ == "__main__":
    main()
