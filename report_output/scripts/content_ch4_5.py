import os
from docx_helpers import (
    add_h1, add_h2, add_h3, add_body, add_bullet, add_numbered_item,
    add_equation, add_code_block, add_styled_table, add_figure
)

FIGS_DIR = os.path.join('report_output', 'figures')


def build_chapters_4_and_5(doc):
    # =========================================================================
    # CHAPTER 4: MULTI-TIER SYSTEM ARCHITECTURE AND DATABASE DESIGN
    # =========================================================================
    add_h1(doc, 'CHAPTER 4: MULTI-TIER SYSTEM ARCHITECTURE AND DATABASE DESIGN', page_break_before=True)

    add_h2(doc, '4.1 Decoupled Four-Tier System Architecture')
    add_body(
        doc,
        'If a location game keeps every game rule inside mobile app memory, players can tamper with state, spoof '
        'coordinates, or introduce conflicting offline claims. On the flip side, hitting a remote database lock for every '
        'map drag or split timer tick makes outdoor workouts sluggish. To keep screen interactions snappy without sacrificing '
        'competitive fairness, we split Territory Runner across four clearly separated tiers (Figure 4.1).'
    )
    add_bullet(
        doc,
        '**Tier 1 — Flutter Mobile Client (`lib/`):** Our client spans 13 feature modules (`auth`, `coach`, `gallery`, '
        '`gameplay`, `history`, `home`, `map`, `onboarding`, `profile`, `routing`, `security`, `social`, `training`) across '
        '261 Dart source files. Reactive `Provider` and `ValueNotifier` controllers isolate 1 Hz GPS updates inside '
        '`RepaintBoundary` widgets while `Clipper2` previews and pure-Dart ML forward passes finish completely offline.'
    )
    add_bullet(
        doc,
        '**Tier 2 — Go Authoritative API and WebSocket Gateway (`backend/`):** Built with Go and the lightweight `chi/v5` '
        'router, this layer terminates REST uploads (`<= 2 MB` cap), checks Firebase RS256 JWT tokens, runs kinematic '
        'anti-cheat and geometry hygiene (`detector.go` and `intersection.go`), broadcasts live WebSocket radar packets '
        '(`ws/hub.go`), proxies AI run debriefs to Gemini 2.5 Flash, and dispatches async FCM alerts under a 5-second timeout.'
    )
    add_bullet(
        doc,
        '**Tier 3 — Spatial Persistence (`PostgreSQL 16 + PostGIS 3.4` and Hermetic Store):** Ownership polygons live as '
        '`MultiPolygon` geometry (`EPSG:4326`) accelerated by GiST spatial indexes. Eighteen paired SQL migrations '
        '(`backend/migrations/000001` through `000018`) lock down relational constraints, while an in-memory `store.Store` '
        'implementation (`memory.go`) supports fast hermetic testing whenever PostgreSQL is unavailable locally.'
    )
    add_bullet(
        doc,
        '**Tier 4 — Offline ML Training and Cross-Language Parity (`ml/`, `test_fixtures/`):** Python 3.14 pipelines train '
        'LightGBM quantile trees and PyTorch CUDA neural nets on GPU hardware, exporting compact JSON models protected by '
        'SHA-256 digests alongside 17 shared JSON test datasets that verify Dart vs. Go calculation agreement.'
    )
    add_figure(
        doc,
        fig_id='Figure 4.1',
        title='Decoupled Four-Tier Architecture of Territory Runner Showing Privacy and Persistence Boundaries',
        img_path=os.path.join(FIGS_DIR, 'fig_4_1_architecture.png'),
        width_in=6.2
    )

    add_h3(doc, 'Feature Module Organization Inside the Flutter Client')
    add_body(
        doc,
        'Breaking our 261 Dart files into focused feature folders kept maintenance manageable as new tools arrived. '
        'Inside `lib/features/`, `auth` handles Google sign-in, Phone OTP PIN entry, and instant Guest onboarding; `home` '
        'surfaces daily quests, GPS readiness chips, and weekly volume bars; `map` drives the OpenStreetMap viewport, `RunHud`, '
        'target rings, ghost runner sheets, SOS alerts, sweat lock, and AMOLED power saving; `gameplay` runs loop capture, '
        'territory state, and incursions; `history` tracks local run logs and export cards; `training` holds flexible 5K and '
        'Pace Builder plans; `social` manages friend requests, 24h duels, squads, feed kudos, and moderation; and `profile` '
        'powers customizable avatar loadouts, faction leaderboards, Monday UTC leagues, offline maps, and privacy settings.'
    )

    add_h2(doc, '4.2 Verified Production Technology Stack (Table 4.1)')
    add_body(
        doc,
        'Table 4.1 lists the verified library versions pulled directly from `pubspec.yaml`, `backend/go.mod`, and our local '
        'toolchain checks so every runtime dependency in this report matches the repository.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 4.1',
        title='Verified Software Libraries and Runtime Versions Across All Architectural Tiers',
        headers=['Architectural Tier', 'Technology / Library', 'Verified Version', 'Core Engineering Responsibility'],
        rows=[
            ['**Tier 1: Mobile Client**', 'Flutter SDK / Dart', '3.47.3 / 3.13.3', 'Cross-platform UI, custom painters, 60 FPS `RepaintBoundary` HUD, `AppIntroGate`.'],
            ['**Tier 1: State & Maps**', '`provider`, `flutter_map`, `latlong2`', '6.1.5 / 8.3.2 / 0.10.1', '`MapRunController` state isolation and OpenStreetMap/CARTO tile rendering.'],
            ['**Tier 1: Client Geo**', '`clipper2`, `geolocator`, `maps_toolkit`', '0.0.3 / 14.0.3 / 3.1.0', 'Local polygon preview, background GNSS streaming, spherical distance checks.'],
            ['**Tier 1: Local Storage**', '`hive`, `flutter_secure_storage`', '2.2.3 / 1.1.0', 'AES-256 crash recovery with KeyStore/Keychain keys, FIFO sync queue, quarantine.'],
            ['**Tier 2: Backend API**', 'Go + `chi/v5` + `gorilla/websocket`', '1.26 (`go1.27`) / 5.5.0 / 1.5.4', 'Authoritative REST API handlers, rate limiting, WebSocket presence hub.'],
            ['**Tier 3: Spatial DB**', 'PostgreSQL + PostGIS + `pgx/v5`', '16 / 3.4 / 5.11.0', 'GiST spatial queries, `ST_Difference`, `ST_Union`, `pg_advisory_xact_lock`.'],
            ['**Tier 3: Migrations**', '`golang-migrate/migrate/v4`', '4.18.2', 'Transactional schema upgrades and rollbacks (`000001`–`000018`).'],
            ['**Tier 4: ML Pipeline**', 'Python + PyTorch + LightGBM', '3.14.6 / 2.11.0+cu128', 'RTX 5070 CUDA training, GeoLife LOUO-CV eval, SHA-256 JSON exports.'],
        ],
        col_ratios=[0.18, 0.27, 0.18, 0.37],
        font_size=9.5
    )

    add_h2(doc, '4.3 End-to-End Run Conquest and Synchronization Sequence')
    add_body(
        doc,
        'Tracing a workout from the runner’s first step to database confirmation shows how offline safety and server '
        'locks work together. Figure 4.2 follows the ten-step conquest pipeline end to end:'
    )
    add_numbered_item(doc, 1, 'When the user taps Start Run, Android launches `FOREGROUND_SERVICE_LOCATION` with a wake lock while writing coordinates into `active_run_recovery`.')
    add_numbered_item(doc, 2, 'Crossing a prior track leg triggers lasso extraction or proximity closing, letting `Clipper2` render an optimistic turf preview offline right away.')
    add_numbered_item(doc, 3, 'To avoid accidental finish taps while pocketing a sweaty phone, ending a run requires holding Finish for `1400 ms`, which saves the payload with a UUID `idempotency_key` into `unsynced_runs_v2`.')
    add_numbered_item(doc, 4, '`SyncQueueService` uploads `POST /v1/runs` with Bearer JWT headers; `handlers.go` rejects bodies over `2 MB`, out-of-order timestamps, and `simulated: true` flags.')
    add_numbered_item(doc, 5, 'Next, `detector.go` checks speed bounds, acceleration jumps, teleportation, `is_mocked` bits, and cadence sanity before handing points to `geo.ProcessTrackWithActivity`.')
    add_numbered_item(doc, 6, 'Inside `postgres.go`, PostgreSQL opens an ACID transaction and acquires `pg_advisory_xact_lock` so overlapping writes never race on stale polygon snapshots.')
    add_numbered_item(doc, 7, 'Any rival territories under an active shield (`cooldown_until > NOW()`) are subtracted via `ST_Difference` *before* calling `ST_Union` with the player’s turf, then tiny fragments (`< 2.0 m2`) get cleaned up.')
    add_numbered_item(doc, 8, 'The backend computes geodesic `net_new + stolen`, recalculates area-weighted strength, enforces the `10,000 XP/day` cap, commits, and returns HTTP `201 Created`.')
    add_numbered_item(doc, 9, 'Once confirmed, Flutter pops the run from `unsynced_runs_v2` and updates map borders to match server-clipped truth.')
    add_numbered_item(doc, 10, 'Finally, non-blocking Go goroutines dispatch FCM v1 push alerts (capped at a 5-second timeout) and WebSocket `territory_under_attack` updates to displaced rivals.')

    add_figure(
        doc,
        fig_id='Figure 4.2',
        title='Ten-Step Run Conquest Lifecycle from Smartphone GNSS Capture to PostGIS Advisory Lock Commit',
        img_path=os.path.join(FIGS_DIR, 'fig_4_2_run_sequence.png'),
        width_in=6.2
    )

    add_h2(doc, '4.4 Spatial Database Schema and 18 PostGIS Migrations')
    add_body(
        doc,
        'Every database change ships as paired `.up.sql` and `.down.sql` scripts embedded right into the Go binary through '
        '`backend/migrations/embed.go`. Across 18 chronological migrations (`000001_init_schema` up to '
        '`000018_add_area_stolen_and_net_accounting.up.sql`), we expanded the PostgreSQL/PostGIS schema step by step to '
        'support lazy territory decay, FCM device tokens, friend and duel uniqueness rules, privacy exclusion zones, '
        'activity categories, step counts, seasonal crews, runner codes, cooldown shields, and separate `area_claimed` / '
        '`area_stolen` columns. Table 4.2b summarizes that migration history and Table 4.2 documents the core tables.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 4.2b',
        title='Chronological Sequence of Embedded PostgreSQL and PostGIS Migrations (000001 to 000018)',
        headers=['Migration IDs', 'Migration Filenames (`backend/migrations/`)', 'Structural Feature Added'],
        rows=[
            ['`000001` – `000004`', '`init_schema`, `territory_strength`, `device_tokens`, `faction_index`', 'Core `users`, `territories` (`GiST`), `runs`, strength decay, FCM push tokens, faction indexes.'],
            ['`000005` – `000009`', '`friends_and_duels`, `privacy_zones`, `activity_type`, `duel_constraints`, `duel_activity_type`', 'Mutual friendships, `50–2000 m` privacy circles, modality split (`walk/run/cycle`), unique duel bounds.'],
            ['`000010` – `000014`', '`user_settings`, `last_decayed_at`, `run_step_count`, `decay_notifications`, `seasons_and_crews`', 'Opt-in feed flag, lazy decay timestamp anchor, cadence steps, cooldown push alerts, Crews (`<= 10`).'],
            ['`000015` – `000018`', '`user_runner_code`, `territory_cooldown`, `social_feed_and_moderation`, `area_stolen_net_accounting`', 'Public `RUN-XXXXXX` IDs, 120-min `cooldown_until` shields, kudos/reports, clean `net_new + stolen` separation.'],
        ],
        col_ratios=[0.18, 0.42, 0.40],
        font_size=9.2
    )
    add_styled_table(
        doc,
        tbl_id='Table 4.2',
        title='PostgreSQL 16 + PostGIS 3.4 Spatial Schema Specification (18 Migrations)',
        headers=['Table Name', 'Keys & Relationships', 'Core Domain & Spatial Columns', 'Constraints & Performance Indexes'],
        rows=[
            ['**`users`**', '`id` (UUID PK)', '`runner_code`, `display_name`, `faction`, `xp`, `level`, `share_runs_with_friends`', '`UNIQUE(runner_code)` (`RUN-XXXXXX`), cascades cleanly on delete.'],
            ['**`territories`**', '`id` (UUID PK), `owner_id` (FK)', '`geom geometry(MultiPolygon, 4326)`, `area_sqm`, `strength`, `cooldown_until`, `last_decayed_at`', 'Spatial `GiST(geom)` index for viewport bounding-box lookups.'],
            ['**`runs`**', '`id` (UUID PK), `user_id` (FK)', '`idempotency_key`, `activity_type`, `area_claimed`, `area_stolen`, `distance_meters`, `step_count`, `status`', '`UNIQUE(user_id, idempotency_key)` keeps upload retries safe.'],
            ['**`duels`**', '`id` (UUID PK), `challenger_id`, `opponent_id`', '`metric`, `target_value`, `xp_stake` (`0–1000`), `activity_type`, `expires_at`', '`uq_duels_active_pair`, `chk_duels_no_self`, activity-locked.'],
            ['**`privacy_zones`**', '`id` (UUID PK), `user_id` (FK)', '`center_lat`, `center_lon`, `radius_m` (`50–2000 m`), `label`', 'Cascade deleted on `DELETE /v1/me`; capped at 5 zones client-side.'],
            ['**`crews` & `feed_kudos`**', '`crew_id`, `run_id` (FK)', '`target_area_sqm`, `reaction` (`kudos`, `clap`, `fire`, `strong`)', 'Crew member cap (max 10); `UNIQUE(run_id, user_id)` on kudos.'],
            ['**`device_tokens`**', '`token`, `user_id` (FK)', 'FCM registration token & client platform identifier', 'Cleaned lazily on invalid push response or account erasure.'],
        ],
        col_ratios=[0.17, 0.21, 0.34, 0.28],
        font_size=9.5
    )

    add_h2(doc, '4.5 Authoritative REST and WebSocket Endpoint Contracts')
    add_body(
        doc,
        'Table 4.3 summarizes the HTTP and WebSocket endpoints wired inside `backend/internal/api/router.go` alongside '
        'per-route validation, rate limiting, and authorization checks.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 4.3',
        title='Verified Backend RESTful API and WebSocket Endpoint Contracts',
        headers=['Method', 'Endpoint Route', 'Primary Operational Role', 'Security, Idempotency & Rate Guard'],
        rows=[
            ['`GET`', '`/healthz`, `/readyz`, `/metrics`', 'Process liveness, DB readiness & Prometheus metrics', 'Optional Bearer `METRICS_TOKEN` on `/metrics`.'],
            ['`GET`', '`/v1/ws`', 'Live radar cells, attack alerts & presence stream', 'Firebase JWT / Dev token; max 3 sockets per user.'],
            ['`POST`', '`/v1/runs`', 'Submit completed GPS route + motion windows', '2 MB cap, `(user_id, idempotency_key)`, anti-cheat gate.'],
            ['`GET`', '`/v1/territories`', 'Bounding-box query of active polygons (`strength > 0`)', 'Evaluates lazy `-15%/day` decay deterministically on read.'],
            ['`PUT`', '`/v1/me/faction`', 'Update team / faction display label', 'Unicode NFKC normalizer + 3 changes per 24h limit.'],
            ['`PUT`', '`/v1/me/privacy-zones`', 'Configure `50–2000 m` exclusion circles', 'Updates WebSocket hub memory filters immediately.'],
            ['`POST`', '`/v1/runs/{id}/coach`', 'Post-run AI coaching feedback (`Gemini 2.5 Flash`)', 'Server-side API key isolation + rule-based fallback.'],
            ['`GET/POST`', '`/v1/friends/*`, `/v1/duels/*`, `/v1/crews/*`', 'Friend discovery, 24h duels, crews & feed moderation', 'Instant symmetric blocks & structured abuse categories.'],
            ['`DELETE`', '`/v1/me`', 'Permanent full account erasure request', 'Atomic cascading delete of territories, runs, duels & zones.'],
        ],
        col_ratios=[0.12, 0.26, 0.31, 0.31],
        font_size=9.5
    )

    add_h2(doc, '4.6 Network Resilience, Exponential Backoff and Offline Failover')
    add_body(
        doc,
        'Cellular reception frequently drops in stairwells, park valleys, or semi-rural areas right as an athlete ends a run. '
        'Inside `lib/services/sync_queue.dart`, `SyncQueueService.computeBackoffDelay` spaces out background retries so temporary '
        'outages recover automatically without draining the battery:'
    )
    add_equation(doc, 'Delay(k) = clamp(1.0 s, 60.0 s,  2^k * (1 + uniform(-0.25, +0.25)))    for k in [1, 5]', '4.1')
    add_body(
        doc,
        'After attempt `6`, the wait stays capped at `60 s`. Meanwhile, `isPermanentFailure` inspects the HTTP status code: '
        'transient faults (`5xx`, `408 Request Timeout`, `429 Too Many Requests`, socket timeouts) stay queued until network '
        'restoration or app foregrounding. Permanent `4xx` rejections (`400 INVALID_LOOP`, `422 ANOMALY_REJECTED`, `400 SIMULATED_RUN_REJECTED`) '
        'halt retries right away and archive the run in `rejected_runs_v1` with a clear explanation for the runner.'
    )

    add_h2(doc, '4.7 Encrypted Hive Storage and Safe Box Quarantine (BoxQuarantineService)')
    add_body(
        doc,
        'Sensitive offline queues (`active_run_recovery`, `unsynced_runs_v2`, `rejected_runs_v1`, `run_logs`) use `HiveAesCipher` '
        'with a 256-bit key stored in Android KeyStore or iOS Keychain through `flutter_secure_storage`. During code review, we noticed '
        'a dangerous bug common in mobile apps: if an OS backup restore leaves Hive files on disk without the matching KeyStore key, '
        'calling `Hive.deleteBoxFromDisk` on an unreadable box silently deletes every unsynced workout.'
    )
    add_body(
        doc,
        'We replaced every destructive delete call with `BoxQuarantineService.safeOpenBox` (`lib/services/box_quarantine_service.dart`). '
        'If opening an encrypted box fails, the service moves unreadable `.hive` and `.lock` files into a timestamped quarantine directory, '
        'logs a single structured warning via `AppLogger`, displays a calm recovery notice, and creates a clean box so the app keeps '
        'running smoothly. We also set `android:allowBackup="false"` and `android:fullBackupContent="false"` in `AndroidManifest.xml` so '
        'cloud backups cannot restore mismatched box blobs.'
    )

    add_h2(doc, '4.8 Real-Time WebSocket Hub with Singleflight Coalescing')
    add_body(
        doc,
        'Our live WebSocket radar hub (`backend/internal/ws/hub.go`) pushes friend sightings and `territory_under_attack` alerts '
        'without letting database lookups stall socket heartbeats:'
    )
    add_bullet(doc, '**Lock-Free Friend Lookups:** Before fanning out presence updates, `Hub` grabs a short read-lock snapshot and calls `mu.RUnlock()` prior to issuing SQL queries so slow queries never block broadcasts.')
    add_bullet(doc, '**`singleflight.Group` Coalescing:** Concurrent cache misses for the same user friend list collapse into a single SQL query (`DefaultFriendsCacheTTL = 60 s`), while `InvalidateFriends(userA, userB)` clears stale caches immediately after friendship updates.')
    add_bullet(doc, '**Bounded Connections & Privacy Delay:** Each account caps at `maxConnsPerUser = 3` open sockets (`outboundBufferSize = 128`) and enforces a default `presenceDelay = 5s` offset alongside instant silence inside privacy circles.')

    add_h2(doc, '4.9 Entity-Relationship Cardinality and Cascade Lifecycle')
    add_body(
        doc,
        'As shown in Figure 4.3, `users` acts as the parent record across owned spatial polygons (`territories`), recorded runs (`runs`), '
        'circular exclusion zones (`privacy_zones`), push tokens (`device_tokens`), and social links. Calling `DELETE /v1/me` triggers an '
        'atomic cascade erasure across every child table.'
    )
    add_figure(
        doc,
        fig_id='Figure 4.3',
        title='PostgreSQL 16 + PostGIS 3.4 Entity-Relationship Cardinality and Cascade Lifecycle',
        img_path=os.path.join(FIGS_DIR, 'fig_4_3_er_schema.png'),
        width_in=6.1
    )

    # =========================================================================
    # CHAPTER 5: COMPUTATIONAL GEOMETRY, BIOMECHANICS AND CONDITIONAL ML
    # =========================================================================
    add_h1(doc, 'CHAPTER 5: COMPUTATIONAL GEOMETRY, BIOMECHANICS AND CONDITIONAL ML', page_break_before=True)
    add_body(
        doc,
        'This chapter walks through the geometry math, GPS filtering, fitness utilities, and machine learning pipelines inside '
        'Territory Runner. For each major module, we explain why it is needed, how the equations work, where it runs, and '
        'what practical trade-offs we accepted.'
    )

    add_h2(doc, '5.1 Azimuthal Tangent Projection and Geodesic Shoelace Parity')
    add_body(
        doc,
        'Evaluating full ellipsoidal spheroid formulas inside a 60 FPS Flutter map loop whenever a GPS tick arrives wastes frame '
        'budget. On the other hand, computing raw latitude/longitude degree polygons introduces severe distortion because East–West '
        'degree spacing shrinks with `cos(latitude)`, producing visible errors even at Panipat (`29.2 deg N`).'
    )
    add_body(
        doc,
        'To stay both fast and accurate, `lib/features/gameplay/polygon_enclosure_engine.dart` and `backend/internal/geo/shoelace.go` '
        'anchor a local equidistant azimuthal tangent plane at the polygon centroid `(lambda_0, phi_0)` using Earth radius `R` and '
        'compute the Shoelace determinant:'
    )
    add_equation(doc, 'x_i = R * (lambda_i - lambda_0) * cos((phi_i + phi_0) / 2),    y_i = R * (phi_i - phi_0)', '5.1')
    add_equation(doc, 'A = 0.5 * | sum_{i=0}^{n-1} (x_i * y_{i+1} - x_{i+1} * y_i) |', '5.2')
    add_body(
        doc,
        'Client previews complete in under 1 millisecond and match PostGIS `ST_Area(geom::geography)` within `< 0.5%` across all 17 '
        'golden fixtures. Because planar tangent math loses global accuracy at continental sizes, both client and server cap any single '
        'loop at `5,000,000 m2` (`5 km2`), well beyond a normal endurance workout.'
    )

    add_h2(doc, '5.2 Dynamic GPS-Scaled Loop Closure and Lasso Snapping')
    add_body(
        doc,
        'Runners should never have to stop and tap the exact starting pixel to seal a loop. At the same time, smartphone GPS accuracy '
        '`sigma_acc` swings between `4 m` under clear open skies and `20 m` beside tall apartment blocks. Our engine handles closure in '
        'two automatic ways (Figure 5.1).'
    )
    add_body(
        doc,
        'First, whenever the newest route segment `P_{n-1}P_n` intersects any earlier segment `P_j P_{j+1}` via 2D cross-product orientation '
        'checks, the engine extracts the exact intersection point `P_int`, seals polygon `[P_int, P_{j+1}, ..., P_{n-1}, P_int]`, and '
        'keeps leading points `[P_0, ..., P_j, P_int]` as an active trailing stem so athletes can chain multiple captures on one run '
        '(Figure 5.1a). Second, if no self-crossing occurs, proximity snapping checks return distance against an accuracy-scaled threshold:'
    )
    add_equation(doc, 'R_eff = clamp(25.0 m, 50.0 m,  35.0 + (Accuracy_m - 10.0) * 0.4)', '5.3')
    add_body(
        doc,
        'Standard `10 m` accuracy (or fixtures with `accuracy == 0`) evaluates to `35.0 m`. Crisp `5 m` fixes tighten toward `33.0 m` '
        '(bounded above `25.0 m`), whereas noisy urban signals expand up to `50.0 m` so slightly drifted returns still close cleanly '
        '(Figure 5.1b). Every loop must also satisfy per-sport geometry floors (`geo/engine.go`) alongside server anti-cheat caps '
        '(`anticheat/detector.go`), compared in Table 5.1.'
    )
    add_figure(
        doc,
        fig_id='Figure 5.1',
        title='Geometric Loop Capture Mechanics: (a) Self-Intersection Lasso Split, (b) Accuracy-Scaled Snap, (c) Hygiene Guards',
        img_path=os.path.join(FIGS_DIR, 'fig_5_1_loop_geometry.png'),
        width_in=6.2
    )
    add_styled_table(
        doc,
        tbl_id='Table 5.1',
        title='Verified Activity Thresholds Across Loop Geometry Engine and Anti-Cheat Detector',
        headers=['Activity Modality', 'Min Loop Area / Perimeter', 'Loop Outlier Cap (`geo/engine.go`)', 'Anti-Cheat Limits Avg / Inst / Teleport (`detector.go`)'],
        rows=[
            ['**Walking**', '`100 m2` / `40 m`', '`15.0 km/h`', '`8.5 km/h` avg / `10.0 km/h` inst / `15.0 m/s` teleport'],
            ['**Running**', '`200 m2` / `60 m`', '`35.0 km/h`', '`22.0 km/h` avg / `25.0 km/h` inst / `35.0 m/s` teleport'],
            ['**Cycling**', '`1,000 m2` / `150 m`', '`60.0 km/h`', '`40.0 km/h` avg / `50.0 km/h` inst / `65.0 m/s` teleport'],
        ],
        col_ratios=[0.17, 0.21, 0.24, 0.38],
        font_size=9.5
    )

    add_h2(doc, '5.3 Net-New Accounting, Shield Pre-Clipping and Weighted Decay')
    add_body(
        doc,
        'Early versions of our prototype either rewarded duplicate XP on repeated neighborhood laps or created double ownership '
        'when players clipped across shielded turf. In `backend/internal/store/postgres.go` (mirrored identically in Go `memory.go` '
        'and Dart `TerritoryService`), four equations control every territory write:'
    )
    add_equation(doc, r'C_claim = Loop_raw \ Union_{r in R_shielded} Geom(r)    [ST_Difference before ST_Union]', '5.4')
    add_equation(doc, 'net_new = Area(ST_Union(G_old, C_claim)) - Area(G_old),  gained = net_new + A_stolen', '5.5')
    add_equation(doc, 'XP_loop = max(5, round((gained + 0.5*A_weak) / 20))   [for gained >= 25.0 m^2]', '5.6')
    add_equation(doc, 'Strength_new = [ Strength_eff*A_undist + 100*(A_defended + net_new) ] / A_new_total', '5.7')
    add_body(
        doc,
        'Territory health (`Strength_eff = max(0, S_0 - 15 * dt_days)`) decays lazily at `15.0` points every 24 hours. After the initial '
        '120-minute cooldown shield expires, a territory falls below the weak `30%` mark in roughly four days and despawns only after '
        'a full `232h` lifecycle including a 72-hour zero-strength recovery grace period. Notice Equation (5.7): touching one small corner '
        'of a huge turf boosts only that defended share proportionally rather than healing neglected far edges. Listing 5.1 shows the PostGIS pattern:'
    )
    add_code_block(
        doc,
        '-- Inside CaptureRunAndMutateTerritories (backend/internal/store/postgres.go)\n'
        'SELECT pg_advisory_xact_lock(hashtext(\'territory_spatial_global_lock\'));\n'
        '-- 1. Subtract active shielded rival polygons BEFORE attacker union:\n'
        'ST_MakeValid(ST_Difference($loop_geom, COALESCE(shielded_rivals_geom, ST_GeomFromText(\'POLYGON EMPTY\', 4326))))\n'
        '-- 2. Strip sliver polygons (< 2.0 m^2) & merge net-new ground atomically:\n'
        'SELECT ST_Area(geom::geography) FROM territories WHERE owner_id = $uid;\n'
        'UPDATE territories SET cooldown_until = NOW() + INTERVAL \'120 minutes\', last_decayed_at = NOW();',
        caption='Listing 5.1: Authoritative PostGIS Advisory Lock and Shield Pre-Clipping Pattern'
    )

    add_h2(doc, '5.4 Signal Hygiene: 4s Smoothing, 2D Kalman Filter, ZUPT and Auto-Pause')
    add_body(
        doc,
        'Real smartphone GPS streams throw noisy jumps near tall concrete walls, zig-zag subtly along straight paths, and wander while '
        'waiting at red lights. When we first ran a stationary desk test without velocity gating, random satellite wander logged '
        '`+728 m` of fake distance while the phone never moved. We fixed that across four sequential stages inside '
        '`SpeedSmoothingPipeline`, `AutoPauseEngine`, and `GpsDistanceFilter` (Figure 5.2):'
    )
    add_numbered_item(doc, 1, '**Accuracy Gate & 4-Second Weighted Speed Smoothing:** `SpeedSmoothingPipeline` drops low-confidence fixes above `30.0 m` accuracy and filters Doppler speed (`>= 0.05 m/s`) or geodesic displacement across a 4.0-second window (`maxHumanSpeedKmh = 75.0 km/h`).')
    add_numbered_item(doc, 2, '**Auto-Pause Hysteresis (`AutoPauseEngine`):** Switches to paused state only when speed stays under `2.5 km/h` for `3` straight seconds *after* initial locomotion (`startupGraceSeconds = 10` in `MapRunController`), resuming cleanly at `>= 3.0 km/h` so stop/go flicker never happens.')
    add_numbered_item(doc, 3, '**2D Local Cartesian Kalman Filter + Zero-Velocity Update (ZUPT):** `GpsDistanceFilter` tracks `[x, y, vx, vy]` on a local tangent anchor (`earthRadius = 6,378,137.0 m`). Whenever `smoothedSpeedKmh < 1.2 km/h` or auto-paused, ZUPT freezes distance accumulation (`delta = 0.0 m`), dropping stationary drift from `+728 m` right down to `0.0 m`.')
    add_numbered_item(doc, 4, '**Gap Segmentation (`> 15 s`):** If satellite fixes vanish inside a tunnel for over `15.0 s`, both client and `engine.go` split the track cleanly rather than drawing fake lines through buildings.')
    add_figure(
        doc,
        fig_id='Figure 5.2',
        title='Real-Time GNSS Signal Hygiene Pipeline and AES-256 Offline Quarantine State Flow',
        img_path=os.path.join(FIGS_DIR, 'fig_5_2_signal_offline.png'),
        width_in=6.2
    )

    add_h2(doc, '5.5 Phase 4 High-Value Athletic Modules (F1–F6)')
    add_body(
        doc,
        'To make Territory Runner genuinely useful as an everyday training log—not just a territory game—we added six local-first '
        'utility modules (Table 5.2) using exact box keys and tolerances verified directly in Dart source files.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 5.2',
        title='Phase 4 High-Value Athletic Modules, Local Hive Storage Keys and Engineering Parameters',
        headers=['Feature Module', 'Verified Hive Box & Authority', 'Core Algorithm & Implemented Behavior'],
        rows=[
            ['**F1: Saved Loops** (`saved_loop_service.dart`)', 'Hive `saved_loops_v1` (100% Local)', 'Planar equirectangular route projection; triggers `40.0 m` off-route warnings; logs PB at `>= 95%` completion.'],
            ['**F2: Training Plans** (`training_plan_service.dart`)', 'Hive `training_plans_v1` (`active_enrollment`)', '8-week *Couch to 5K* & 4-week *Pace Builder* (`plan_pace_builder_4w`) with shame-free rolling schedules.'],
            ['**F3: Auto-Laps & Pace Bands** (`auto_lap_service.dart`, `pace_target.dart`)', 'Local Memory + Run Log Splits', '1,000 m / 1,609 m lap triggers; `PaceTarget` checks pace band (`±15 s` default tolerance); 20s-debounced tones.'],
            ['**F4: Weekly Recap** (`weekly_recap_service.dart`)', 'Local Aggregated Run History', 'Monday 00:00 calendar rollup over real runs (`!run.simulated`); computes week deltas & mean strength.'],
            ['**F5: City Exploration Fog** (`exploration_service.dart`)', 'Hive `exploration_cells_v1` (Local Only)', 'Maps tracks to `0.001 deg` (~111 m equatorial / ~97 m at 29 deg N) grid tiles while skipping privacy zones.'],
            ['**F6: Tiered Wardrobe Badges** (`tiered_achievement_service.dart`)', 'Hive `achievements_timeline_v1`', 'Tracks cumulative distance, territory area, streak days & explored tiles across Bronze–Platinum wardrobe tiers.'],
        ],
        col_ratios=[0.24, 0.25, 0.51],
        font_size=9.5
    )

    add_h3(doc, '5.5.1 Progressive Curriculum Structure of Built-In Training Plans')
    add_body(
        doc,
        'Strict calendar programs frustrate beginners by breaking a plan after one busy exam week or rainy morning. Instead, '
        '`TrainingPlanService` saves completed workout IDs (`completedWorkoutIds` inside `UserPlanEnrollment`) without penalty '
        'deadlines. Table 5.2b summarizes the verified schedules coded inside `lib/models/training_plan.dart`.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 5.2b',
        title='Verified Weekly Progression Structure of Built-In Training Plans (lib/models/training_plan.dart)',
        headers=['Curriculum Plan (`id`)', 'Duration / Cadence', 'Progressive Session Breakdown', 'Target Distance Curve'],
        rows=[
            ['**Run/Walk to 5K** (`plan_couch_to_5k`)', '8 Weeks / 3 sessions/wk',
             'Week 1: 1m run / 2m walk x 6 (`Foundation`). Week 2: 90s jog / 2m walk x 5 (`Aerobic Base`). Weeks 3–8 build up via `fiveByTwoFastOneEasy` intervals to the `5K Graduation Run`.',
             'Scales linearly from `2.2 km` (Week 1) and `2.5 km` (Week 2) by `+0.5 km/week` up to `5.5 km` in Week 8.'],
            ['**Pace Builder** (`plan_pace_builder_4w`)', '4 Weeks / 3 sessions/wk',
             'Day 2: `Tempo Speed Repeats` (5x 2m fast / 1m jog). Day 4: `Aerobic Threshold Cruise`. Day 6: `Endurance Territory Claim` exploring outer loops.',
             'Week 1–4 curve: Day 2 `3.5 + 0.4w km`, Day 4 `4.0 + 0.5w km`, Day 6 `5.5 + 0.5w km`.'],
        ],
        col_ratios=[0.22, 0.18, 0.38, 0.22],
        font_size=9.2
    )

    add_h2(doc, '5.6 Conditional ML Philosophy and RTX 5070 Hardware Setup')
    add_body(
        doc,
        'We intentionally avoided forcing deep neural networks into problems where exact geometry or physics rules already excel. '
        'Following `docs/ML_DECISION.md`, machine learning was used only where messy continuous telemetry causes flat formulas '
        'to break down, trained on our ASUS TUF Gaming A16 laptop carrying an **NVIDIA GeForce RTX 5070 Laptop GPU (8 GB VRAM, '
        'PyTorch 2.11.0+cu128)**. Table 5.3 explains where ML was adopted vs. left disabled.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 5.3',
        title='Conditional Machine Learning Adoption vs. Deterministic Rule Decision Matrix',
        headers=['System Problem', 'Final Engineering Choice', 'Evidence-Based Justification'],
        rows=[
            ['**Energy Expenditure Estimation**', '**Adopted:** Monotone LightGBM Quantiles (`calorie_trees.json`)', 'Absorbs GPS Doppler speed jitter & elevation noise while delivering calibrated `[P10, P50, P90]` bands locally.'],
            ['**Tactical Incursion & Ghost Pacing**', '**Adopted:** Multi-Task PyTorch Net (`TacticalGuardianNet`)', 'Blends 8 fatigue, grade, cadence & density signals across 3 heads (`72,710` params, `1.51 MB` JSON).'],
            ['**GPS Anti-Cheat Enforcement**', '**Rejected Black-Box ML:** Deterministic Rules (`detector.go`)', 'GeoLife LOUO-CV (`311,383` windows) proved pure-GPS ML flags `1.21%` of walkers and misses slow stop-and-go buses.'],
            ['**Polygon Union & Shield Clipping**', '**Rejected ML:** Exact Geometry (`PostGIS` + `Clipper2`)', 'Competitive map fairness needs `1e-13` geometric determinism, never approximate probabilities.'],
        ],
        col_ratios=[0.24, 0.29, 0.47],
        font_size=9.5
    )

    add_h2(doc, '5.7 Monotone LightGBM Calorie Surrogate and TacticalGuardianNet')
    add_body(
        doc,
        '**Calorie Surrogate Ensemble (`ml/calories/train_calorie_surrogate.py`):** Rather than displaying an overconfident point number, '
        'we generated **120,000 synthetic kinematic samples** derived from ACSM running/walking formulas [1], Minetti et al. fifth-order '
        'slope cost curves for steep grades (`|grade| > 6%`) [2], and Mifflin-St Jeor resting energy equations [3]. Realistic mobile '
        'Doppler noise (`±0.25 km/h`), slope jitter (`±0.008`), cadence noise, and `±5.5%` metabolic economy variation were injected cleanly. '
        'Training three LightGBM quantile models (`alpha = 0.10, 0.50, 0.90`) with `monotone_constraints = [1, 1, 1, 0, 1]` guarantees '
        'predicted burn rate never decreases when weight, speed, slope, or climb rate rises. Exported as pure-Dart trees (`calorie_trees.json`, '
        '`605.5 KB`, SHA-256 `d00dfa74...`), runtime `CalorieModelEngine` enforces `P10 <= P50 <= P90` and falls back to analytical physiology '
        'if the hash check fails. We note clearly that this model is a fast surrogate over established physiology equations and was not tested against lab VO2 carts.'
    )
    add_body(
        doc,
        '**TacticalGuardianNet (`ml/tactical_ai/train_tactical_guardian_net.py`):** On the RTX 5070 Laptop GPU, we trained a residual '
        'multi-task PyTorch network (**72,710 trainable parameters**, **100 epochs**, batch size 512, AdamW + CosineAnnealingLR, SmoothL1Loss) '
        'across **100,000 synthetic physics-heuristic samples** (Figure 5.3b). Eight normalized telemetry features flow through a shared '
        'LayerNorm + LeakyReLU(0.1) encoder and residual block before branching into three prediction heads (`Incursion Sprint/Duration`, '
        '`Crate Detour`, and `Ghost P10/P50/P90 Multipliers`). Training converged to `best_val_loss = 7.67e-6` (`0.0043 m/s` sprint MAE, '
        '`0.0529 s` duration MAE, `0.0880 m` detour MAE, `0.0002` multiplier MAE), exporting `1.51 MB` of JSON weights verified by '
        '`TacticalAiEngine` (`SHA-256: 02a828d0...`). Like the calorie model, this network acts as a smooth offline surrogate over synthetic rules.'
    )
    add_figure(
        doc,
        fig_id='Figure 5.3',
        title='Pure-Dart On-Device ML Topologies: (a) Monotone LightGBM Calorie Surrogate, (b) 72,710-Param Residual TacticalGuardianNet',
        img_path=os.path.join(FIGS_DIR, 'fig_5_3_ml_architecture.png'),
        width_in=6.2
    )

    add_h2(doc, '5.8 Honest Audit of Anti-Cheat ML Rejection on GeoLife Benchmarks')
    add_body(
        doc,
        'Before trusting any ML classifier on the Go API, we tested four candidate models (Rule Baseline, Logistic Regression, LightGBM, '
        'and 1D-CNN + GRU) across **311,383 real GPS windows from 61 subjects** in Microsoft Research GeoLife v1.3 [9]. Using strict 5-fold '
        'Leave-One-User-Out cross-validation (`GroupKFold` by `user_id`) prevented subject leakage, and all 22 input features came '
        'purely from GPS coordinates without synthesizing fake accelerometer cadence. Because `ml/data/app_traces/` currently holds **0** '
        'synchronized phone IMU traces, the Tier 2 cadence ensemble (`ml_ensemble.go`) stays disabled (`ENABLE_CADENCE_MODEL=false`) by default in `detector.go`.'
    )
    add_body(
        doc,
        'Even though LightGBM hit `0.9456` PR-AUC and caught `92.80%` of high-speed trains, urban buses caught in stop-and-go traffic reached only '
        '`31.04%` recall at a 1% false-positive cap while legitimate `walk` trips suffered `1.21%` false flags, and geographic offset replay '
        'attacks bypassed pure-ML detectors (`0%–48%`). Turning off server ML auto-bans protected honest runners from unfair rejections while keeping '
        '`ml_ensemble.go` verified and ready once future smartphone IMU field logs are gathered.'
    )

    add_h2(doc, '5.9 Geometry Hygiene, Collinear Pruning and Thinness Guards')
    add_body(
        doc,
        'Runners regularly hit a dead-end street, pivot 180 degrees, and retrace their sidewalk. Without `intersectionEpsilon = 1e-13` collinear '
        'overlap checks inside `backend/internal/geo/intersection.go`, exact back-and-forth spurs trip false self-intersection rejections or yield '
        'zero-area bowties. Our backend trims collinear spurs automatically, blocks thin slivers failing the isoperimetric quotient (`4 * pi * A / P^2 < 0.02`, '
        'returning `"Loop too thin"`), discards microscopic PostGIS shards under `2.0 m2`, fills tiny holes under `10.0 m2`, and asserts union monotonicity (`Area(union) >= max(A, B)`).'
    )

    add_h3(doc, '5.9.1 Algorithmic Time and Space Complexity Analysis')
    add_body(
        doc,
        'Long endurance workouts can record up to `20,000` GPS fixes (`MAX_POINTS_PER_RUN` in `handlers.go`), so bounding runtime complexity keeps both frame times and Go latency predictable:'
    )
    add_bullet(doc, '**Real-Time Signal Filters (`SpeedSmoothing`, `GpsDistanceFilter`):** Constant `O(1)` compute and fixed state `[x, y, vx, vy]` per 1 Hz GNSS update (`<= 5` points retained inside the 4-second smoothing buffer).')
    add_bullet(doc, '**Mini-Map RDP Simplification (`path_decimator.dart`):** Average `O(n log n)` execution (`O(n^2)` worst case), shrinking thousands of raw vertices down cleanly before painting on `Canvas.drawPath`.')
    add_bullet(doc, '**Authoritative PostGIS Transaction (`postgres.go`):** GiST R-tree bounding-box indexing filters candidate overlaps in `O(log M + k)` time before executing `ST_Difference` and `ST_Union` over just the `k` touching neighbors.')
    add_bullet(doc, '**On-Device ML Forward Passes:** `CalorieModelEngine` walks shallow boosted trees in microseconds (`O(T * D)`), and `TacticalGuardianNet` evaluates fixed dense layers over 72,710 float weights completely offline.')
