<div align="center">

<img src="docs/assets/logo.png" width="96" alt="Territory Runner Logo" />

# Territory Runner

**Server-Authoritative Real-Time GPS Territory Conquest & Athletic Platform**

*Claim arbitrary closed-loop GPS polygons on foot, defend turf from rivals, race 14-day neighborhood seasons, and get real-time kinematic anti-cheat verification and AI coaching.*

<p>
  <a href="https://github.com/Ayush-00-hui/Territory-Runner-Game/actions/workflows/ci.yml"><img src="https://github.com/Ayush-00-hui/Territory-Runner-Game/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Flutter_Tests-847%20Passing-18181B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter Tests" />
  <img src="https://img.shields.io/badge/Go_Tests-11%20Packages%20Passing-00ADD8?style=flat-square&logo=go&logoColor=white" alt="Go Tests" />
  <img src="https://img.shields.io/badge/Analyze-0%20Warnings-22C55E?style=flat-square&logo=dart&logoColor=white" alt="Flutter Analyze" />
  <img src="https://img.shields.io/badge/PostGIS-16%20%7C%2039%20Migrations-4169E1?style=flat-square&logo=postgresql&logoColor=white" alt="PostGIS" />
  <img src="https://img.shields.io/badge/License-MIT-71717A?style=flat-square" alt="License" />
</p>

[Architecture](#architecture) • [Showcase](#showcase) • [Quickstart](#quickstart) • [Project Structure](#project-structure) • [API Reference](#api-reference) • [Configuration](#configuration) • [Testing & CI](#testing--ci) • [Documentation](#documentation)

</div>

---

## Overview

Traditional fitness trackers record passive 1D polylines, while location games constrain players to rigid hexes or portals. **Territory Runner** turns real-world running, walking, and cycling into continuous 2D spatial gameplay:

- **Organic Closed-Loop Capture:** Cross back within your dynamic GPS-scaled closure radius ($25.0\text{ m} \le R \le 50.0\text{ m}$) to snap a polygon. A **Snap-to-Close** haptic and visual beacon triggers inside `30 m`.
- **Server-Authoritative Spatial Engine:** PostgreSQL 16 + PostGIS 3.4 computes `ST_Union`, `ST_Difference`, geodesic area, and **120-minute territory defense shields** inside transaction-scoped `pg_advisory_xact_lock` locks—eliminating spatial race conditions.
- **Live Border Breach & Loop Guidance:** Real-time overlap detection highlights contested rival turf with live stealable $\text{m}^2$, alongside turn-by-turn loop guidance cues (`Turn left/right in X m`).
- **Swiss Monochrome Editorial UI:** Minimal high-contrast theme (`#0A0A0C` / `#141417` dark, `#FAFAFA` crisp alabaster accent, `#EF4444` rival red, `#F4F4F5` light), custom `BasketballSpinner` & `RunningShoeProgressBar` loaders, Bento Home with **Daily Pulse** carousel, adaptive **DynamicMapHudPill**, **Obsidian Midnight** map filter, and **Personal Heatmap** layer.
- **Offline-First & Background Hardened:** Local Clipper2 optimistic preview + Hive FIFO sync queue + crash recovery box + Android foreground service wakelock.
- **Multi-Tier ML Anti-Cheat & AI Coaching:** Deterministic Tier 1 kinematic gate, Tier 2 LightGBM ensemble, and a PyTorch TorchScript GPS Transformer (`ml/models/gps_transformer_scripted.pt`) returning `ml_human_confidence` and `ml_transport_mode`, plus Gemini 2.5 Flash post-run coaching.
- **14-Day Turf Seasons & Social Competition:** Neighborhood Top-3 podiums, Faction standings, Crews with shared goals, Head-to-Head Duels, Friends, and live WebSocket + FCM HTTP v1 intrusion alerts.

---

<a id="showcase"></a>

## Visual Showcase

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/home_screen.png" width="100%" alt="Home Dashboard" /><br />
      <b>Home & Daily Pulse</b><br />
      <sub>Bento layout with Daily Pulse carousel, readiness forecast, and daily quests.</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/map_screen.png" width="100%" alt="Territory Map" /><br />
      <b>Map, Heatmap & Defense Shields</b><br />
      <sub>OpenStreetMap basemap with Obsidian Midnight filter, 60fps marker tweening, and territory overlays.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/live_run.png" width="100%" alt="Live Run HUD" /><br />
      <b>Adaptive Dynamic HUD Pill</b><br />
      <sub>Live pace, cadence, Snap-to-Close beacon, Border Breach m², and turn-by-turn cues.</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/tools_sheet.png" width="100%" alt="Training & Telemetry Tools" /><br />
      <b>Telemetry, Seasons & Coaching</b><br />
      <sub>Metabolic calorie engine, OSRM loop planning, 14-day Turf Seasons, and AI coaching.</sub>
    </td>
  </tr>
</table>

---

<a id="architecture"></a>

## System Architecture

```mermaid
flowchart LR
    subgraph Client ["Flutter Mobile & Web Client"]
        UI["Swiss Monochrome UI & Map HUD"]
        Loc["Foreground GNSS + ZUPT Filter"]
        Clipper["Clipper2 Optimistic Preview"]
        Hive[("Hive Offline Queue & Recovery")]
        UI <--> Loc
        Loc --> Clipper --> Hive
    end

    subgraph Backend ["Go 1.26 Backend (chi + gorilla/websocket)"]
        API["REST API (/v1/*)"]
        Hub["WebSocket Presence Hub"]
        Gate["Tier 1 Kinematic + Tier 2 LightGBM"]
        Coach["Gemini 2.5 Flash Coach"]
        Push["FCM HTTP v1 Notifier"]
        API --> Gate
        API --> Hub
        API --> Coach
        API --> Push
    end

    subgraph ML ["Python ML Sidecar"]
        PT["TorchScript GPS Transformer"]
    end

    subgraph DB ["PostgreSQL 16 + PostGIS 3.4"]
        PG[("pg_advisory_xact_lock\nST_Union / ST_Difference")]
    end

    Hive -- "HTTPS + Idempotency-Key" --> API
    UI <-- "WSS /v1/ws" --> Hub
    Gate -- "HTTP Inference" --> PT
    API <-- "pgx/v5" --> PG
```

---

<a id="quickstart"></a>

## Quickstart

### Prerequisites

- **Docker & Docker Compose** (for PostGIS + backend stack)
- **Go 1.26+** (for running or testing the backend locally)
- **Flutter SDK 3.47+ / Dart 3.13+** (for mobile/web client)
- **Python 3.10+** with PyTorch (optional, for the live TorchScript GPS Transformer sidecar)

### 1. Start Backend + PostGIS with Docker Compose

```bash
git clone https://github.com/Ayush-00-hui/Territory-Runner-Game.git
cd Territory-Runner-Game
docker compose up --build
```

This starts PostgreSQL 16 (`postgis/postgis:16-3.4-alpine` on `:5432`) and the Go backend on `http://localhost:8080` in `AUTH_MODE=dev` with automatic migrations enabled.

### 2. Run the Go Backend & Python ML Sidecar Locally (Optional)

```bash
# Terminal 1: TorchScript GPS Transformer inference server
python -m pip install -r ml/requirements.txt
python ml/serve_transformer.py

# Terminal 2: Go API server
cd backend
go run ./cmd/server
```

### 3. Launch the Flutter App

```bash
flutter pub get

# Android Emulator (10.0.2.2 maps to host localhost)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Physical device on LAN or local desktop/web
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

---

<a id="project-structure"></a>

## Project Structure

```text
territory_runner/
├── lib/                        # Flutter application (Dart 3.13)
│   ├── features/               # Feature modules: auth, coach, gallery, gameplay, history,
│   │                           #   home, map, onboarding, profile, routing, security, social, training
│   ├── models/                 # Domain models (territories, seasons, runs, leaderboards)
│   ├── services/               # API client, WebSocket, Hive offline queue, GNSS, version check
│   └── ui/                     # Swiss Monochrome theme tokens, BasketballSpinner, RunningShoeProgressBar
├── backend/                    # Go 1.26 server
│   ├── cmd/server/             # Service entrypoint
│   ├── internal/
│   │   ├── anticheat/          # Tier 1 kinematic rules & Tier 2 LightGBM evaluator
│   │   ├── api/                # chi HTTP router, handlers, rate limiting, /v1/config
│   │   ├── auth/               # Firebase RS256 JWT verifier & dev-mode auth middleware
│   │   ├── coach/              # Gemini 2.5 Flash post-run coaching generator
│   │   ├── config/             # Environment configuration & safety guards
│   │   ├── geo/                # Spatial math & polygon validation
│   │   ├── league/             # Weekly tiers & 14-day Turf Seasons
│   │   ├── notify/             # FCM HTTP v1 push notifications
│   │   ├── store/              # PostgreSQL/PostGIS & in-memory repositories
│   │   └── ws/                 # Real-time WebSocket presence & intrusion hub
│   └── migrations/             # 39 SQL schema & PostGIS migration files
├── ml/                         # Machine learning & anti-cheat pipeline
│   ├── calories/               # Metabolic calorie surrogate training & calibration
│   ├── data/                   # Real-trace import & GeoLife dataset tooling
│   ├── features/               # Shared 22-feature kinematic extractor
│   ├── models/                 # gps_transformer_scripted.pt & LightGBM artifacts
│   ├── tactical_ai/            # Route & tactical AI helpers
│   └── serve_transformer.py    # Local TorchScript inference endpoint
├── test/                       # 847+ Flutter unit, widget, and golden tests
├── integration_test/           # End-to-end integration suites
├── docs/                       # Engineering dossiers, architecture notes & store checklists
├── scripts/                    # Developer automation organized into ops/, ml/, and docs/
├── tool/                       # Dart developer tooling (generate_interval_audio.dart)
├── .github/workflows/          # ci.yml & release_check.yml
└── docker-compose.yml          # Local PostGIS + Go backend stack
```

---

<a id="api-reference"></a>

## API Reference

All `/v1/*` endpoints (except `/v1/config` and `/v1/ws` handshake) require `Authorization: Bearer <firebase-jwt>` in production or `X-Dev-User: <user-id>` when `AUTH_MODE=dev` and `ENV=development`.

| Group | Method & Path | Purpose |
| :--- | :--- | :--- |
| **System** | `GET /healthz`, `GET /readyz`, `GET /metrics` | Liveness, PostGIS readiness, and service metrics |
| **App Config** | `GET /v1/config` | Public client version gate (`min_supported_build`, `latest_version`, `play_store_url`) |
| **Real-Time** | `GET /v1/ws` | WebSocket stream for live runner presence & intrusion alerts |
| **Profile & Privacy** | `GET/PUT/DELETE /v1/me`, `GET/PUT /v1/me/settings`, `GET/PUT /v1/me/privacy-zones`, `GET /v1/users/search` | Athlete profile, account erasure, preferences, and geodesic privacy zones |
| **Runs & Coach** | `POST /v1/runs`, `GET /v1/runs`, `POST /v1/runs/{id}/coach` | Idempotent run submission (returns `ml_human_confidence` & `ml_transport_mode`), run history, and Gemini AI coaching |
| **Territory & Seasons** | `GET /v1/territories`, `GET /v1/leaderboard`, `GET /v1/league/current`, `GET /v1/seasons/current`, `GET /v1/factions/standings`, `PUT /v1/me/faction` | Polygon map queries, leaderboards, weekly leagues, 14-day Turf Seasons, and factions |
| **Social & Crews** | `/v1/friends/*`, `/v1/duels/*`, `/v1/feed/*`, `/v1/crews/*`, `/v1/moderation/*` | Friend requests, duels, kudos, crews/goals, blocking, and reporting |
| **Push** | `POST /v1/device-token` | Register FCM device token for background turf alerts |

---

<a id="configuration"></a>

## Configuration

| Variable | Default | Description |
| :--- | :--- | :--- |
| `PORT` | `8080` | HTTP/WebSocket listen port |
| `ENV` | `production` | Runtime environment (`development`, `staging`, `production`) |
| `AUTH_MODE` | `firebase` | `firebase` (RS256 JWT) or `dev` (requires `ENV=development`) |
| `DATABASE_URL` | `postgres://runner:runnerpass@localhost:5432/territory_runner?sslmode=disable` | PostgreSQL + PostGIS connection string |
| `RUN_MIGRATIONS` | `false` | Set `true` to run `backend/migrations/` on startup |
| `FIREBASE_PROJECT_ID` | `""` | Required when `AUTH_MODE=firebase` |
| `GEMINI_API_KEY` | `""` | Enables Gemini post-run AI coaching |
| `GEMINI_MODEL` | `gemini-2.5-flash` | Gemini model identifier |
| `ENABLE_CADENCE_MODEL` | `false` | Enables Tier 2 ML cadence/transformer evaluation (`ENABLE_ML_TIER2` alias supported) |
| `ALLOWED_ORIGINS` | `""` | Comma-separated CORS origins (required in production unless `ALLOW_ANY_ORIGIN=true`) |
| `MAX_POINTS_PER_RUN` | `20000` | Maximum GPS samples accepted per run submission |
| `MAX_RUN_DURATION_SECONDS` | `86400` | Maximum run duration (24 hours) |

---

<a id="testing--ci"></a>

## Testing & CI

### Local Verification Suite

```powershell
# 1. Go backend unit & integration tests (11 packages)
cd backend
go test ./...
cd ..

# 2. Dart formatting check (432+ files)
dart format --output=none --set-exit-if-changed .

# 3. Static analysis (must report 0 warnings/errors)
flutter analyze --fatal-warnings --no-pub

# 4. Flutter unit, widget & golden tests (847+ tests)
flutter test --no-pub --reporter compact
```

### Continuous Integration

- **CI Pipeline ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)):** Runs `dart format` check, `flutter analyze --fatal-warnings`, `flutter test --coverage`, `gofmt`, and Go backend tests on pushes and PRs.
- **Release Check ([`.github/workflows/release_check.yml`](.github/workflows/release_check.yml)):** Validates release build readiness.

---

<a id="documentation"></a>

## Documentation & Dossiers

| Document | Scope |
| :--- | :--- |
| [Game Mechanics](docs/MECHANICS.md) | Loop closure math, 120-min defense shields, net-new vs. stolen accounting |
| [Design System](docs/DESIGN.md) & [UX Checklist](docs/UX_CHECKLIST.md) | Minimal editorial tokens, WCAG AA contrast, 320px / 2.0x text scaling |
| [ML Decision Record](docs/ML_DECISION.md) & [AIML Evaluation](docs/AIML_EVALUATION.md) | LightGBM 22-feature ensemble, TorchScript GPS Transformer, calorie surrogate |
| [Threat Model](docs/THREAT_MODEL.md) & [Security Policy](SECURITY.md) | STRIDE analysis, JWT verification, rate limiting, vulnerability reporting |
| [Privacy Policy](docs/PRIVACY.md) | Client redaction, server privacy exclusion zones, account deletion |
| [Deployment Guide](docs/DEPLOYMENT.md) & [Store Readiness](docs/STORE_READINESS.md) | Docker production setup, Render/PostGIS tuning, Android/iOS permissions |
| [Architecture Notes](docs/STUDY_NOTES.md) & [Viva Cheatsheet](docs/VIVA.md) | Trade-off analysis (`pg_advisory_xact_lock`, Clipper2, lazy decay) |
| [Contributing Guide](CONTRIBUTING.md) | Branching, style conventions, and PR checklist |

---

## License

Licensed under the [MIT License](LICENSE).
