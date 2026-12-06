"""
Lightweight TorchScript Inference Server for Territory Runner GPS Transformer.
Loads ml/models/gps_transformer_scripted.pt and serves POST /predict on :8090.
"""

from __future__ import annotations

import json
import math
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import numpy as np
import torch

MODEL_PATH = Path(__file__).resolve().parent / "models" / "gps_transformer_scripted.pt"
SEQ_LEN = 29
MODES = ["legit_cycle", "legit_walk_run", "vehicle"]

_model = None


def load_model():
    global _model
    if _model is None:
        _model = torch.jit.load(str(MODEL_PATH), map_location="cpu")
        _model.eval()
    return _model


def _haversine_m(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(max(0.0, 1.0 - a)))


def points_to_tensor(points: list[dict]) -> torch.Tensor:
    feats = np.zeros((SEQ_LEN, 5), dtype=np.float32)
    if len(points) < 2:
        return torch.from_numpy(feats).unsqueeze(0)

    # Resample or take last SEQ_LEN + 1 points
    pts = points[-(SEQ_LEN + 1) :]
    prev_speed = 0.0
    prev_bearing = 0.0
    rows = []
    for i in range(1, len(pts)):
        a, b = pts[i - 1], pts[i]
        dt = max(0.5, (b.get("timestamp_ms", i * 1000) - a.get("timestamp_ms", (i - 1) * 1000)) / 1000.0)
        dist = _haversine_m(a["lat"], a["lng"], b["lat"], b["lng"])
        speed = dist / dt
        accel = (speed - prev_speed) / dt
        bearing = math.degrees(math.atan2(b["lng"] - a["lng"], b["lat"] - a["lat"]))
        turn = abs(((bearing - prev_bearing + 180.0) % 360.0) - 180.0)
        acc = float(b.get("accuracy", 8.0) or 8.0)
        rows.append([speed, accel, turn, acc, dt])
        prev_speed = speed
        prev_bearing = bearing

    n = min(len(rows), SEQ_LEN)
    feats[-n:] = np.array(rows[-n:], dtype=np.float32)
    return torch.from_numpy(feats).unsqueeze(0)


class TransformerHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self._send_json(200, {"status": "ok", "model": MODEL_PATH.name})
            return
        self._send_json(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/predict":
            self._send_json(404, {"error": "not found"})
            return
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        payload = json.loads(body.decode("utf-8"))
        points = payload.get("points", [])

        model = load_model()
        tensor = points_to_tensor(points)
        with torch.no_grad():
            anom_prob, mode_probs, _ = model(tensor)
        prob = float(anom_prob.item())
        probs = mode_probs.squeeze(0).tolist()
        mode_idx = int(np.argmax(probs))
        self._send_json(
            200,
            {
                "anomaly_prob": round(prob, 4),
                "human_confidence": round((1.0 - prob) * 100.0, 2),
                "is_anomaly": prob >= 0.85,
                "transport_mode": MODES[mode_idx] if mode_idx < len(MODES) else "unknown",
            },
        )

    def _send_json(self, code: int, data: dict):
        raw = json.dumps(data).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def log_message(self, format, *args):
        return


if __name__ == "__main__":
    load_model()
    port = int(os.environ.get("ML_PORT", "8090"))
    server = ThreadingHTTPServer(("127.0.0.1", port), TransformerHandler)
    print(f"GPS Transformer inference server listening on http://127.0.0.1:{port}", flush=True)
    server.serve_forever()
