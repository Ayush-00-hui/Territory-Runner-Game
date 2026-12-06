package anticheat

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/Ayush-00-hui/Territory-Runner-Game/backend/internal/geo"
)

// MLInferenceResult holds predictions from the TorchScript GPS Transformer sidecar.
type MLInferenceResult struct {
	AnomalyProb     float64 `json:"anomaly_prob"`
	HumanConfidence float64 `json:"human_confidence"`
	IsAnomaly       bool    `json:"is_anomaly"`
	TransportMode   string  `json:"transport_mode"`
}

type mlPointPayload struct {
	Lat         float64 `json:"lat"`
	Lng         float64 `json:"lng"`
	TimestampMs int64   `json:"timestamp_ms"`
}

type mlPredictRequest struct {
	Points []mlPointPayload `json:"points"`
}

// EvaluateWithMLSidecar queries the local GPS Transformer HTTP endpoint if configured
// (via endpoint arg or ML_SIDECAR_URL env var) with a strict 450ms timeout.
func EvaluateWithMLSidecar(ctx context.Context, endpoint string, points []geo.TrackPoint) (*MLInferenceResult, error) {
	if strings.TrimSpace(endpoint) == "" {
		endpoint = strings.TrimSpace(os.Getenv("ML_SIDECAR_URL"))
	}
	if endpoint == "" {
		return nil, nil
	}

	reqPoints := make([]mlPointPayload, 0, len(points))
	for _, pt := range points {
		reqPoints = append(reqPoints, mlPointPayload{
			Lat:         pt.Latitude,
			Lng:         pt.Longitude,
			TimestampMs: pt.Timestamp.UnixMilli(),
		})
	}

	payload, err := json.Marshal(mlPredictRequest{Points: reqPoints})
	if err != nil {
		return nil, err
	}

	reqCtx, cancel := context.WithTimeout(ctx, 450*time.Millisecond)
	defer cancel()

	url := strings.TrimRight(endpoint, "/") + "/predict"
	req, err := http.NewRequestWithContext(reqCtx, http.MethodPost, url, bytes.NewReader(payload))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "application/json")

	client := &http.Client{Timeout: 450 * time.Millisecond}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	var out MLInferenceResult
	if err := json.NewDecoder(resp.Body).Decode(&out); err != nil {
		return nil, err
	}
	return &out, nil
}
