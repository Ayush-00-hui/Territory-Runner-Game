package anticheat

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/Ayush-00-hui/Territory-Runner-Game/backend/internal/geo"
)

func TestEvaluateWithMLSidecar_Success(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/predict" {
			t.Fatalf("unexpected path: %s", r.URL.Path)
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"anomaly_prob":0.06,"human_confidence":94.0,"is_anomaly":false,"transport_mode":"legit_walk_run"}`))
	}))
	defer srv.Close()

	base := time.Now().UTC()
	res, err := EvaluateWithMLSidecar(context.Background(), srv.URL, []geo.TrackPoint{
		{Latitude: 51.5074, Longitude: -0.1278, Timestamp: base},
		{Latitude: 51.5076, Longitude: -0.1278, Timestamp: base.Add(2 * time.Second)},
	})
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}
	if res == nil || res.HumanConfidence != 94.0 || res.TransportMode != "legit_walk_run" {
		t.Fatalf("unexpected ML result: %+v", res)
	}
}

func TestEvaluateWithMLSidecar_DisabledWhenUnset(t *testing.T) {
	res, err := EvaluateWithMLSidecar(context.Background(), "", nil)
	if err != nil || res != nil {
		t.Fatalf("expected nil result when endpoint unset, got res=%+v err=%v", res, err)
	}
}
