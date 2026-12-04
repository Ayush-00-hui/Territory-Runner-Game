from docx_helpers import (
    add_h1, add_h2, add_body, add_code_block, add_styled_table
)


def build_appendices(doc):
    # =========================================================================
    # APPENDIX A: MATHEMATICAL SYMBOL LEDGER
    # =========================================================================
    add_h1(doc, 'APPENDIX A: MATHEMATICAL SYMBOL LEDGER', page_break_before=True)
    add_body(
        doc,
        'Table A.1 consolidates the geometric, physiological, concurrency, and spatial grid symbols used across '
        'Chapters 1 through 8 alongside their canonical measurement units and source modules.'
    )
    add_styled_table(
        doc,
        tbl_id='Table A.1',
        title='Formal Mathematical Symbols, Domains and Codebase Definitions',
        headers=['Symbol / Expression', 'Units / Domain', 'Definition Inside Territory Runner'],
        rows=[
            ['`(lambda_i, phi_i)`', 'Degrees (`EPSG:4326`)', 'WGS84 longitude and latitude coordinates of recorded GPS vertex `i`.'],
            ['`(x_i, y_i)`', 'Meters (Local Tangent)', 'Equidistant azimuthal projection offset centered at polygon centroid `(lambda_0, phi_0)`.'],
            ['`R`', '`6,378,137.0 m`', 'WGS84 semi-major earth radius constant used in spherical tangent transforms.'],
            ['`R_eff`', 'Meters (`[25.0, 50.0]`)', 'Accuracy-scaled dynamic proximity loop closure threshold (`35.0 m` at `10 m` or absent acc).'],
            ['`P_int`', '2D Intersection Point', 'Exact crossing coordinate between segment `P_{n-1}P_n` and `P_j P_{j+1}` via cross product.'],
            ['`net_new`, `A_stolen`', 'Square meters (`m2`)', 'Server-computed geodesic new territory expansion and rival ground carved via `ST_Area`.'],
            ['`C_claim`', 'Valid `MultiPolygon`', 'Candidate attacker loop after subtracting shielded rival territories via `ST_Difference`.'],
            ['`Strength(t)`', 'Percentage (`[0.0, 100.0]`)', 'Area-weighted territory defense health decaying lazily at `-15.0%` per 24 hours.'],
            ['`Cooldown`', '`120 minutes` (`2 hours`)', 'Post-capture immune shield window stored in `territories.cooldown_until`.'],
            ['`XP_loop`', 'Integer Points', 'Loop experience reward `max(5, round((gained + 0.5*A_weak)/20))` subject to `10,000/day` cap.'],
            ['`Q_iso`', 'Dimensionless (`[0, 1]`)', 'Isoperimetric quotient `4 * pi * A / P^2`; loops below `0.02` rejected as thin slivers.'],
            ['`epsilon_col`', '`1e-13`', 'Collinear segment overlap tolerance in `backend/internal/geo/intersection.go`.'],
            ['`P10, P50, P90`', '`kcal/min`', 'Non-crossing monotone quantile energy expenditure estimates from `CalorieModelEngine`.'],
            ['`(CellLat, CellLon)`', 'Grid Indices (`0.001 deg`)', 'Local offline `exploration_cells_v1` tiles (~111 m equatorial, ~97 m at 29 deg N).'],
            ['`Delay(k)`', 'Seconds (`[1.0, 60.0]`)', 'Exponential sync backoff `2^k` plus uniform `+-25%` jitter (`sync_queue.dart`).'],
        ],
        col_ratios=[0.22, 0.22, 0.56],
        font_size=9.5
    )

    # =========================================================================
    # APPENDIX B: VERIFIED AUTHORITATIVE API & WEBSOCKET JSON SPEC
    # =========================================================================
    add_h1(doc, 'APPENDIX B: AUTHORITATIVE API AND WEBSOCKET PAYLOAD SPEC', page_break_before=True)
    add_body(
        doc,
        'The JSON payloads below match the exact field names verified in `lib/services/api_client.dart` (`submitRun`), '
        '`backend/internal/api/handlers.go` (`SubmitRunRequest`), `backend/internal/geo/types.go` (`TrackPoint`), and '
        '`backend/internal/ws/` WebSocket event structures.'
    )
    add_code_block(
        doc,
        '// POST /v1/runs (Client -> Go Backend, Max Body = 2 MB)\n'
        '{\n'
        '  "idempotency_key": "550e8400-e29b-41d4-a716-446655440000",\n'
        '  "activity_type": "running",\n'
        '  "duration_seconds": 1085,\n'
        '  "distance_meters": 3120.4,\n'
        '  "step_count": 3240,\n'
        '  "client_preview": {\n'
        '    "area_claimed": 10240.5,\n'
        '    "xp_awarded": 512\n'
        '  },\n'
        '  "points": [\n'
        '    {\n'
        '      "latitude": 29.2104,\n'
        '      "longitude": 77.0182,\n'
        '      "timestamp": "2026-12-02T04:10:00Z",\n'
        '      "speed": 2.95,\n'
        '      "heading": 42.5,\n'
        '      "is_mocked": false\n'
        '    }\n'
        '  ]\n'
        '}',
        caption='Listing B.1: Verified Authoritative Run Submission Request Payload (POST /v1/runs)'
    )
    add_code_block(
        doc,
        '// HTTP 201 Created Response Summary (Go Server -> Flutter Client)\n'
        '{\n'
        '  "run_id": "a94c3102-881e-4cd1-9e12-104d01f98a22",\n'
        '  "status": "accepted",\n'
        '  "area_claimed_sqm": 10218.2,\n'
        '  "area_stolen_sqm": 3500.0,\n'
        '  "xp_awarded": 686,\n'
        '  "new_level": 4\n'
        '}',
        caption='Listing B.2: Server Run Acceptance Summary Returned for Client Reconciliation'
    )
    add_code_block(
        doc,
        '// Server -> Displaced Rival WebSocket Push Packet (GET /v1/ws)\n'
        '{\n'
        '  "type": "territory_under_attack",\n'
        '  "attacker_name": "ShadowStrider",\n'
        '  "area_claimed_sqm": 3500.0,\n'
        '  "message": "ShadowStrider carved 3,500 m2 of your territory"\n'
        '}',
        caption='Listing B.3: Real-Time Territory Attack Event Delivered Over WebSocket Hub'
    )
    add_styled_table(
        doc,
        tbl_id='Table B.1',
        title='Verified HTTP Status Codes and Rejection Semantics for Run Submission',
        headers=['Status', 'Error Code String', 'Triggering Validation Condition', 'Client Queue Behavior'],
        rows=[
            ['`400`', '`INVALID_JSON`', 'Malformed JSON body or invalid field types in request.', 'Halts retries; moves to `rejected_runs_v1`.'],
            ['`400`', '`SIMULATED_RUN_REJECTED`', 'Payload carries `"simulated": true` from modified client.', 'Halts retries immediately; 0 XP/area granted.'],
            ['`400`', '`INVALID_LOOP`', 'Fails perimeter, area `< 25 m2` floor, thinness (`< 0.02`), or crosses itself.', 'Halts retries; shows friendly loop explanation.'],
            ['`401`', '`UNAUTHORIZED`', 'Missing or invalid Firebase RS256 Bearer JWT.', 'Pauses WS/API retries until token refresh.'],
            ['`409`', '`IDEMPOTENCY_CONFLICT`', 'Submitted `idempotency_key` already belongs to a different UID.', 'Stops retry cleanly to prevent cross-account replay.'],
            ['`413`', '`PAYLOAD_TOO_LARGE`', 'Serialized run exceeds `2 MB` `http.MaxBytesReader` limit.', 'Rejected permanently without backend OOM risk.'],
            ['`422`', '`ANOMALY_REJECTED`', 'Triggers velocity, teleport, accel, `is_mocked`, or cadence gate.', 'Halts retries; archives payload in `rejected_runs_v1`.'],
        ],
        col_ratios=[0.11, 0.28, 0.35, 0.26],
        font_size=9.2
    )

    # =========================================================================
    # APPENDIX C: REGRESSION, PARITY AND SECURITY TEST MATRIX
    # =========================================================================
    add_h1(doc, 'APPENDIX C: REGRESSION, PARITY AND SECURITY TEST MATRIX', page_break_before=True)
    add_body(
        doc,
        'Tables C.1 through C.3 record the verified Flutter client suites, package-by-package Go backend test timings, '
        'and the complete list of all 17 cross-language test fixtures stored inside `test_fixtures/`.'
    )
    add_styled_table(
        doc,
        tbl_id='Table C.1',
        title='End-to-End Automated Test Suites Across Flutter Client, Static Hygiene and Release Build',
        headers=['Check ID', 'Target Test Suite / Tool Command', 'Technical Scope Verified', 'Observed Outcome'],
        rows=[
            ['**TC-01**', '`dart format --output=none --set-exit-if-changed .`', 'Canonical Dart formatting across all 382 source/test files', 'Passed (`0` unformatted files).'],
            ['**TC-02**', '`flutter analyze --fatal-warnings`', 'Full type safety & deprecated API hygiene across `lib/` and `test/`', 'Passed (`No issues found!` in `72.5s`).'],
            ['**TC-03**', '`flutter test --reporter compact`', '804 unit, controller, geometry, ML, F1–F6, social & widget tests', '**804 / 804 passed (`0` failed)**.'],
            ['**TC-04**', '`test/services/box_quarantine_service_test.dart`', 'Corrupted Hive box handling without deleting workout history', 'Passed (quarantine backup created safely).'],
            ['**TC-05**', '`test/text_scale_overflow_test.dart`', '`2.0x` large-font rendering across core screens on `390x844` frame', 'Passed (`0` RenderFlex overflows).'],
            ['**TC-06**', '`flutter build apk --release`', 'Android API 36 production release binary with R8 minification', 'Built `app-release.apk` (**72.59 MB**).'],
        ],
        col_ratios=[0.10, 0.34, 0.34, 0.22],
        font_size=9.3
    )
    add_styled_table(
        doc,
        tbl_id='Table C.2',
        title='Go Backend Package-by-Package Observed Test Execution (go vet and go test -count=1)',
        headers=['Go Package Path', 'Verified Responsibility', 'Observed Result & Time'],
        rows=[
            ['`backend/internal/anticheat`', 'Velocity limits, teleport/accel gates, `ml_ensemble.go` SHA checks', '**ok** (`0.968 s`)'],
            ['`backend/internal/api`', 'REST routing, idempotency, 2 MB bounds, error codes, observability', '**ok** (`1.066 s`)'],
            ['`backend/internal/auth`', 'Firebase RS256 certificate verification & dev mode context handling', '**ok** (`1.632 s`)'],
            ['`backend/internal/coach`', 'Gemini 2.5 Flash prompt guardrails & deterministic fallback coach', '**ok** (`1.273 s`)'],
            ['`backend/internal/config`', 'Environment variable validation & server startup defaults', '**ok** (`0.457 s`)'],
            ['`backend/internal/geo`', 'Shoelace parity, `1e-13` collinear pruning, `MaskPath` privacy scrubber', '**ok** (`0.531 s`)'],
            ['`backend/internal/league`', 'Monday 00:00 UTC league cohort rollover & tier calculation', '**ok** (`0.468 s`)'],
            ['`backend/internal/notify`', 'FCM HTTP v1 push dispatcher & 5-second timeout cancellation', '**ok** (`1.344 s`)'],
            ['`backend/internal/store`', 'Hermetic memory store parity, net-new math, shield clipping & decay', '**ok** (`0.461 s`)'],
            ['`backend/internal/ws`', 'WebSocket hub `singleflight` friend filtering & privacy zone suppression', '**ok** (`6.109 s`)'],
            ['`backend/migrations`', 'Embedded SQL migration embedding & UP/DOWN sequence validation', '**ok** (`0.738 s`)'],
        ],
        col_ratios=[0.30, 0.46, 0.24],
        font_size=9.2
    )
    add_styled_table(
        doc,
        tbl_id='Table C.3',
        title='Complete Inventory of All 17 Cross-Language Test Fixtures (test_fixtures/)',
        headers=['Fixture Filename', 'Verification Category', 'Edge Condition Validated'],
        rows=[
            ['`golden_valid_loop.json`', 'Standard Loop Parity', 'Clean running circuit matching client Shoelace & PostGIS area.'],
            ['`golden_lasso_loop.json`', 'Lasso Extraction', 'Intersecting approach stem splits loop cleanly while keeping trail.'],
            ['`golden_loop_with_crossing.json`', 'Intersection Math', 'Validates cross-product point extraction `P_int` accuracy.'],
            ['`golden_figure_8.json`', 'Self-Crossing Reject', 'Ensures hourglass intersections do not emit invalid ring topologies.'],
            ['`golden_two_loops.json`', 'Chained Captures', 'Two sequential closures extracted cleanly within a single continuous run.'],
            ['`golden_broken_gap.json`', 'Signal Dropout', 'Gap `> 15.0 s` breaks polyline cleanly instead of drawing false chord.'],
            ['`golden_gap_with_jump.json`', 'Dropout + Jump', 'Guards against unrealistic displacement immediately after GPS loss.'],
            ['`golden_very_long_gap.json`', 'Extended Loss', 'Verifies clean segment reset across long tunnel outages.'],
            ['`golden_pause_resume.json`', 'Stationary Dwell', 'Confirms `10 min` pause thresholds & `50 m` displacement limits.'],
            ['`golden_tiny_loop.json`', 'Floor Rejection', 'Small perimeter/area loop blocked identically across Dart and Go.'],
            ['`golden_running_tiny_loop.json`', 'Running Floor', 'Below `200 m2` / `60 m` threshold cleanly rejected.'],
            ['`golden_cycling_tiny_loop.json`', 'Cycling Floor', 'Below `1,000 m2` / `150 m` cycling threshold rejected.'],
            ['`golden_walking_valid_loop.json`', 'Walking Valid', 'Valid slow walking loop (`>= 100 m2`, `>= 40 m`) accepted.'],
            ['`golden_cycling_valid_loop.json`', 'Cycling Valid', 'Valid larger cycling circuit (`>= 1,000 m2`, `>= 150 m`) accepted.'],
            ['`golden_huge_loop.json`', 'Ceiling Cap', 'Guards single-run human maximum area limit (`5,000,000 m2`).'],
            ['`anomaly_vectors.json`', 'Anti-Cheat Vectors', 'Synthetic teleport & excessive speed traces flagged by `detector.go`.'],
            ['`parity_200_windows.json`', 'Kinematic Parity', '200 telemetry windows asserting identical Dart/Go speed calculations.'],
        ],
        col_ratios=[0.33, 0.23, 0.44],
        font_size=8.8
    )

    # =========================================================================
    # APPENDIX D: SOURCE REPOSITORY MODULE DIRECTORY
    # =========================================================================
    add_h1(doc, 'APPENDIX D: SOURCE REPOSITORY MODULE DIRECTORY', page_break_before=True)
    add_body(
        doc,
        'Table D.1 lists verified repository file paths across Flutter, Go backend, SQL migrations, Python ML, '
        'and cross-language test fixtures so evaluators can jump directly to each subsystem implementation.'
    )
    add_styled_table(
        doc,
        tbl_id='Table D.1',
        title='Verified Core Source Code Modules Across Flutter, Go Backend, Migrations and Python ML',
        headers=['Verified Repository Path', 'Architectural Tier', 'Primary Engineering Responsibility'],
        rows=[
            ['`lib/main.dart`', 'Flutter Bootstrap', 'Provider injection, off-screen tab `TickerMode`, bottom navigation shell.'],
            ['`lib/ui/widgets/app_intro_animation.dart`', 'UI Reveal', 'Smooth `2200ms` animated running-loop intro with reduced-motion skip.'],
            ['`lib/features/map/controllers/map_run_controller.dart`', 'Run State', '1 Hz GNSS stream orchestration, startup grace, auto-laps & loop alerts.'],
            ['`lib/features/gameplay/polygon_enclosure_engine.dart`', 'Client Geometry', 'Lasso intersection extraction, dynamic `25–50 m` closure & `Clipper2` preview.'],
            ['`lib/services/gps_distance_filter.dart`', 'Signal Filter', '2D local Cartesian Kalman filter + ZUPT (`1.2 km/h`) stationary drift gate.'],
            ['`lib/services/box_quarantine_service.dart`', 'Storage Safety', 'Non-destructive encrypted Hive box recovery without wiping user history.'],
            ['`lib/services/sync_queue.dart`', 'Offline Sync', 'AES-256 `unsynced_runs_v2` queue, `2s–60s` backoff & `rejected_runs_v1`.'],
            ['`lib/services/calorie_model_engine.dart`', 'On-Device ML', 'Pure-Dart LightGBM `[P10, P50, P90]` calorie inference & SHA-256 verify.'],
            ['`lib/services/tactical_ai_engine.dart`', 'On-Device ML', 'Pure-Dart forward pass for 72,710-param `TacticalGuardianNet` (`02a828d0...`).'],
            ['`lib/services/exploration_service.dart`', 'Local Fog Grid', '`0.001 deg` offline exploration cells with privacy-zone exclusion.'],
            ['`lib/services/saved_loop_service.dart`', 'Saved Loops', 'Local Hive route guidance (`saved_loops_v1`) & 40m off-route detection.'],
            ['`lib/services/training_plan_service.dart`', 'Training Plans', 'Shame-free `training_plans_v1` progression for 5K and Pace Builder.'],
            ['`lib/services/privacy_zone_service.dart`', 'Privacy Zones', 'Manages up to 5 circular exclusion zones (`50–2000 m` radius).'],
            ['`backend/internal/api/handlers.go` & `router.go`', 'Go REST Gateway', '`POST /v1/runs`, idempotency conflict check, rate limits, privacy APIs.'],
            ['`backend/internal/store/postgres.go` & `models.go`', 'Spatial Persistence', '`pg_advisory_xact_lock`, `ST_Difference` before union, `-15%/day` weighted decay.'],
            ['`backend/internal/geo/engine.go` & `intersection.go`', 'Go Geometry', '`1e-13` collinear overlap pruning, `4piA/P^2 >= 0.02` check & `Shoelace`.'],
            ['`backend/internal/anticheat/detector.go` & `ml_ensemble.go`', 'Anti-Cheat Engine', 'Deterministic per-sport speed/accel/teleport gates & Tier 2 flag guard.'],
            ['`backend/internal/ws/hub.go`', 'WebSocket Hub', '`singleflight` friend caching, 5s presence delay & live zone suppression.'],
            ['`backend/migrations/000001`..`000018`', 'Database Schema', '18 versioned PostgreSQL + PostGIS schema upgrade and rollback SQL pairs.'],
            ['`ml/calories/train_calorie_surrogate.py`', 'ML Pipeline', '120k noisy physiological samples & monotone LightGBM quantile exporter.'],
            ['`ml/tactical_ai/train_tactical_guardian_net.py`', 'GPU ML Pipeline', 'PyTorch CUDA trainer for multi-task pacing & crate detour (`RTX 5070`).'],
            ['`test_fixtures/` & `scripts/balance_simulation.py`', 'Parity & Sim', '17 shared Dart/Go JSON geometry fixtures + 4-week economy simulator.'],
        ],
        col_ratios=[0.36, 0.16, 0.48],
        font_size=8.9
    )

    # =========================================================================
    # APPENDIX E: VIVA-VOCE ARCHITECTURAL DESIGN Q&A
    # =========================================================================
    add_h1(doc, 'APPENDIX E: VIVA-VOCE ARCHITECTURAL DESIGN QUESTIONS AND ANSWERS', page_break_before=True)
    add_body(
        doc,
        'Table E.1 prepares concise technical defenses for twelve evaluator questions likely to arise during the '
        'Minor Project-I viva examination, grounding every trade-off in verified source files and test runs.'
    )
    add_styled_table(
        doc,
        tbl_id='Table E.1',
        title='Technical Viva-Voce Questions and Evidence-Grounded Architectural Answers',
        headers=['No.', 'Examiner Question', 'Concise Technical Answer Supported by Project Evidence'],
        rows=[
            ['**Q1**', 'Why use `pg_advisory_xact_lock` instead of optimistic locking or Redis locks?',
             'Optimistic concurrency aborts busy overlapping `ST_Difference` transactions and retries under load, wasting DB CPU. Redis introduces external split-brain failure risks. PostgreSQL advisory locks serialize spatially inside Postgres and auto-release cleanly on `COMMIT` or `ROLLBACK`.'],
            ['**Q2**', 'Why subtract shielded rival territories before calling `ST_Union` on the runner?',
             'Skipping rival updates without clipping the attacker polygon would insert the overlapping region into the attacker row, creating double ownership across two players. Calling `ST_Difference` before union keeps ownership disjoint cleanly.'],
            ['**Q3**', 'Why did you reject black-box machine learning for backend GPS anti-cheat?',
             'GeoLife LOUO-CV across 311,383 windows proved pure-GPS models miss stop-and-go urban buses (`31.04%` recall at `1%` FPR) and risk banning `1.21%` of walkers. Explicit physics caps + `is_mocked` give 0% false bans while `ml_ensemble.go` stays off until real IMU logs arrive.'],
            ['**Q4**', 'How does your client keep Shoelace preview accurate against PostGIS without complex ellipsoidal math?',
             'It projects polygon vertices onto a centroid-anchored equidistant azimuthal tangent plane adjusted by `cos(lat)`. Across 17 shared fixtures up to `5 km2`, divergence stays under `0.5%` in `< 1 ms`.'],
            ['**Q5**', 'What happens if an Android phone backup restores Hive files whose KeyStore encryption key vanished?',
             'First, `android:allowBackup="false"` stops OS cloud restore of mismatched blobs. Second, if decryption still fails, `BoxQuarantineService` moves corrupted files to timestamped quarantine instead of calling `deleteBoxFromDisk`, saving evidence cleanly.'],
            ['**Q6**', 'Why remove `BackdropFilter` blur on the Run HUD and navigation bar?',
             'Real-time `sigma: 20` backdrop blurs allocate a full GPU `saveLayer` pass every frame over moving OpenStreetMap tiles. Swapping them for semi-opaque Obsidian cards inside `RepaintBoundary` made scrolling and map panning smooth.'],
            ['**Q7**', 'Are your LightGBM Calorie and PyTorch Tactical models validated on clinical lab subjects?',
             'No—and our report states this clearly. Both models are fast, noise-tolerant **surrogates** trained on 120k ACSM/Minetti samples and 100k physics-heuristic samples respectively, keeping biometric weights locally on-device.'],
            ['**Q8**', 'How do you stop someone from gaining unlimited XP by running the same square loop daily?',
             'Because the server calculates `net_new = Area(new_geom) - Area(old_geom)`. Re-running intact turf yields `net_new = 0 m2`, refreshing defense strength back toward 100% via area weighting without inflating leaderboard area or XP.'],
            ['**Q9**', 'How are home addresses hidden from friends and live WebSocket radar?',
             'Users can configure up to 5 circular privacy zones (`50–2000 m`). Coordinates inside zones are stripped locally from exploration fog and GPX exports, censored server-side in friend feeds, and suppressed completely in `ws/hub.go`.'],
            ['**Q10**', 'Were all PostgreSQL/PostGIS SQL queries executed on this local Windows workstation?',
             'Local Windows verification ran all 804 Flutter tests and all 11 Go packages via the in-memory parity store because local Docker Desktop was stopped; containerized PostGIS integration suites run on CI Linux runners.'],
            ['**Q11**', 'How do you prevent accidental finish taps or fake indoor demo runs from corrupting leaderboards?',
             '`HoldToFinishButton` requires a continuous `1400 ms` press to seal a run, while Demo Mode runs carry `isSimulated = true`, drop before `unsynced_runs_v2`, and fail at the server with `HTTP 400 SIMULATED_RUN_REJECTED`.'],
            ['**Q12**', 'Why ship pure-Dart JSON model trees instead of bundling ONNX or TensorFlow Lite native C++ runtimes?',
             'Tree and matrix inference in pure Dart runs in microseconds without bloating multi-ABI native `.so` binaries, keeps the release APK at `72.59 MB`, and verifies weights cleanly with SHA-256 checksums (`d00dfa74...` and `02a828d0...`).'],
        ],
        col_ratios=[0.06, 0.31, 0.63],
        font_size=9.1
    )
