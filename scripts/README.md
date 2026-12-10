# Production & Development Automation Scripts

This directory houses automated developer operations, database maintenance, smoke testing, ML training, and documentation tooling for Territory Runner.

## Directory Layout

- **`scripts/ops/`**: Database backup/restore (`backup_db.sh`, `restore_db.sh`) and end-to-end backend smoke tests (`smoke_test.sh`, `smoke_test.ps1`).
- **`scripts/ml/`**: Model training and balance simulation scripts (`balance_simulation.py`, `train_anomaly_model.py`, `train_atlas_coach.py`, `train_locomotion_verifier.py`, `train_loop_closure_intent.py`, `train_route_loop_synthesizer.py`, `train_spatial_road_gnn.py`).
- **`scripts/docs/`**: Documentation compilation helpers (`build_study_notes_pdf.py`).

## Usage Examples

### 1. Database Backup & Restore
```bash
# Backup local or remote database
./scripts/ops/backup_db.sh "postgres://runner:runnerpass@localhost:5432/territory_runner?sslmode=disable"

# Restore database from archive
./scripts/ops/restore_db.sh backups/territory_runner_backup_20261128.dump "postgres://runner:runnerpass@localhost:5432/territory_runner?sslmode=disable"
```

### 2. End-to-End Backend Smoke Testing
```bash
# On Linux / macOS:
./scripts/ops/smoke_test.sh http://localhost:8080

# On Windows PowerShell:
.\scripts\ops\smoke_test.ps1 -BaseUrl "http://localhost:8080"
```
