# Territory Runner — Easy-Language Viva Notes & Examiner Counter-Questions

> **Quick Reference for Minor Project-I Viva (B.Tech CSE AI&ML)**  
> **Project Title:** Territory Runner: Server-Authoritative Real-Time GPS Territory Capture and Offline-Resilient Athletic Fitness Platform  
> **Scope:** Client App (Flutter), Backend Server (Go + PostgreSQL/PostGIS), Offline ML & Tests  

---

## 1. 30-Second Elevator Pitch (Say This First When Asked "What Is Your Project?")

> **Speak Naturally:** "Sir/Ma'am, **Territory Runner** is an offline-first outdoor fitness and strategy app built with Flutter, Go, PostgreSQL + PostGIS, and on-device machine learning. Unlike Strava which only saves a private route line, or Pokemon GO which forces runners to stop at fixed map checkpoints, our app lets an athlete simply run a natural closed loop anywhere outdoors. The phone previews the polygon locally, keeps the run safe in AES-256 encrypted storage even with zero internet, and sends it to our Go server. The server validates the physics to stop vehicle cheating, uses PostgreSQL advisory locks (`pg_advisory_xact_lock`) so two runners cannot capture the same area at once, clips away shielded rival areas, and awards XP strictly on newly claimed or stolen territory. For privacy and fairness, all sensitive health stats stay strictly on the user's phone, where a monotone LightGBM model predicts calorie intervals locally."

---

## 2. Why Did We Build This? (The 4 Core Problems Solved)

Keeping the context clear makes almost every architecture question easy to answer:

| Problem in Existing Apps | Why It Happens | How Territory Runner Fixes It |
| :--- | :--- | :--- |
| **1. Repeat-Run XP Farming** | Naive games award XP from raw polygon area even on the same park block. | `net_new = Area(Old ∪ Claim) − Area(Old)`. Re-running old turf gives **0 new area** (heals strength toward 100%, zero farming). |
| **2. Two Players Claiming Same Turf** | Concurrent runs read old geometry at the same time (race condition). | Server acquires **`pg_advisory_xact_lock`**, subtracts rivals on a **120-min shield (`ST_Difference`)** before player `ST_Union`. |
| **3. GPS Drift & Lost Offline Runs** | Traffic-light drift adds fake meters; wiping broken local storage deletes runs. | **2D Kalman + ZUPT** (`< 1.2 km/h` freezes drift: `+728 m -> 0.0 m`). Broken Hive boxes move to **`BoxQuarantineService`** instead of deleting. |
| **4. Unfair ML Bans & Privacy Leaks** | Pure-GPS ML confuses slow urban buses/joggers; raw tracks leak home address. | Server enforces deterministic speed limits (`25/10/50 km/h` + `is_mocked`), keeps ML cadence disabled cleanly, and blurs tracks in **50–2000 m** privacy zones. |

---

## 3. Tech Stack Cheat Sheet ("What + Why We Chose It")

| Layer | Technology / Tool | Simple Explanation of "Why This?" |
| :--- | :--- | :--- |
| **Mobile App** | **Flutter 3.47.3 / Dart 3.13.3**, `provider`, `flutter_map`, `clipper2`, `geolocator` | Single codebase with smooth 60 FPS rendering; `clipper2` handles fast 2D polygon union/difference previews locally on the phone. |
| **Offline Safe Box** | **Hive + `HiveAesCipher`** + `flutter_secure_storage` | Works cleanly in parks/tunnels with zero network; encryption keys stay in Android KeyStore (`android:allowBackup="false"`). |
| **Backend API** | **Go 1.27.0 (`chi/v5`)**, Firebase RS256 JWT, WebSocket hub (`singleflight`) | Low latency, built-in goroutines for concurrent sync and WebSockets, strict 2 MB request limit, and token-bucket rate limiting. |
| **Spatial Database** | **PostgreSQL 16 + PostGIS 3.4** (`EPSG:4326`, `GiST(geom)`), `18` SQL migrations | Native spatial geometry math (`ST_Difference`, `ST_Union`, `ST_MakeValid`) + transaction-scoped **`pg_advisory_xact_lock`**. |
| **Zero-Docker Dev Test** | **`memory.go`** in-memory Go parity store | Mirrors all PostgreSQL net-new, shield, and decay rules in RAM so backend tests run anywhere without needing Docker live. |
| **On-Device ML** | **Pure-Dart LightGBM JSON** (`605.5 KB`) + **PyTorch MLP** (`1.51 MB`, `72,710` params) | Runs offline on CPU inside Dart with zero heavy C++/TFLite native binary bloat and **zero upload** of user weight, height, age, or sex. |
| **Map Tiles** | **OpenStreetMap** (`flutter_map` + `TileCacheService`) | Free open cartography following OSM policy (`ALLOW_TILE_PREFETCH=false`, 7-day local cache, custom `User-Agent`). |

---

## 4. Essential Mechanics Explained Simply

### A. How Loop Capture & Area Math Work (Client–Server Parity)
- **Why not plain `(lat, lon)` math?** Degrees shrink near the poles! At `29.2° N` (North India), latitude and longitude scales differ, skewing polygon areas.
- **How we solve it:** Both Dart (`polygon_enclosure_engine.dart`) and Go (`shoelace.go`) project vertices onto a flat local tangent plane centered at the loop centroid `(λ₀, φ₀)` using Earth radius `R = 6,378,137.0 m`, then compute exact area with the **Shoelace formula**.
- **Two ways a loop closes without tapping the screen:**
  1. **Self-Intersection Lasso:** If your new GPS step crosses an earlier segment (`1e-13` collinear check), it extracts that closed loop automatically and keeps the tail path so you can chain multiple loops in one run.
  2. **Accuracy-Scaled Proximity Snap:** When you walk/run back near the start, closure radius scales cleanly with GPS accuracy: `R_eff = clamp(25 m, 50 m, 35 + 0.4 × (Accuracy − 10))`.
- **Sliver Protection:** Thin needle-like shapes failing **isoperimetric quotient `4πA / P² < 0.02`** are rejected, out-and-back collinear spurs are trimmed, and GPS gaps longer than **`15.0 s`** split the path rather than drawing false straight lines across buildings.
- **Cross-Language Proof:** Verified across **17 shared JSON golden fixtures** between Dart and Go with **`< 0.5%`** area difference.

### B. Signal Hygiene & Zero Data Loss Offline Pipeline
1. **Accuracy Gate (`SpeedSmoothingPipeline`):** Drops noisy fixes worse than **`30.0 m`** accuracy and smooths speed over a **4.0-second** window.
2. **Smart Auto-Pause (`AutoPauseEngine`):** Ignores the first **10 seconds** (startup curb grace), pauses if speed stays **`< 2.5 km/h` for 3 seconds**, and resumes at **`>= 3.0 km/h`**.
3. **2D Kalman + ZUPT (Zero-Velocity Update):** If smoothed speed drops below **`1.2 km/h`**, accumulated distance freezes completely—tested in stationary desk logs cutting **`+728 m`** of fake GPS drift down to **`0.0 m`**.
4. **Non-Destructive Storage & Sync:** Completed runs save into **`unsynced_runs_v2`** (AES-256 encrypted) with a UUID `Idempotency-Key`.
   - If a Hive box file ever turns unreadable after an OS KeyStore reset, **`BoxQuarantineService`** moves the corrupt files into a timestamped backup folder (**never calling `deleteBoxFromDisk`**!).
   - **`SyncQueueService`** retries temporary `5xx/408/429` errors with **`2s–60s`** exponential backoff (±25% jitter). Permanent `4xx` rejections (`ANOMALY_REJECTED`, `SIMULATED_RUN_REJECTED`) stop retrying and archive into **`rejected_runs_v1`**.

### C. Territory Economy, Defense & Game Rules
- **Minimum Claim Trigger:** Must gain at least **`25.0 m²`** to earn XP; daily XP is capped at **`10,000 XP/day`**.
- **Shield Protection:** Every capture/defense gives a **`120-minute`** shield cooldown so rivals cannot instantly steal it while you cool down.
- **Area-Weighted Lazy Decay:** Strength drops lazily at **`15.0` points per 24 hours** (computed at query/capture time rather than wasteful cron jobs). Running one corner only restores that overlapping portion by area weight (`Eq. 7`), not magically 100% of a huge empire!
- **4-Week Balance Simulation (`scripts/balance_simulation.py`):** Verified fair growth across Casual (`82,507 m²`, Lvl 6), Daily (`541,964 m²`, Lvl 16), and Power (`1,648,607 m²`, Lvl 30) players without runaway inflation.

### D. Privacy-by-Design & Safety Engineering
- **Sensitive Body Metrics Stay Local:** Weight, height, age, biological sex, calories, step counts, exploration fog cells (`0.001°`), Ghost Runner replays (`run_log_v1` using Discrete Fréchet distance), and SOS emergency contacts **NEVER leave the phone** (`POST /v1/runs` does not even accept them!).
- **Dual-Layer Privacy Zones (Up to 5 zones, `50–2000 m`):** GPS tracks and GPX/GeoJSON exports omit points inside privacy circles, friend feed thumbnails (`geo.MaskPath`) mask them, and WebSocket live locations drop automatically when either sender or viewer is inside an exclusion zone.
- **WebSocket Safety:** Live sharing defaults to **`'off'`**; when opted in, coordinates snap to a **25 m grid**, delay by **5 seconds**, strip speed/heading, target precision-6 Geohash cells (capped at 200 recipients & 3 connections/user), and authenticate via `Sec-WebSocket-Protocol` headers (never URL query tokens).
- **Friend Sharing & Isolation:** Feed sharing defaults to `false`; Demo/simulated tracks (`SIMULATED_RUN_REJECTED`) never enter synced leaderboards or Monday UTC leagues.

### E. Honest Machine Learning Story (Crucial for CSE AI&ML Teachers!)
1. **Why Server ML Anti-Cheat Is Intentionally Disabled (`ENABLE_CADENCE_MODEL=false`):**
   - We trained and benchmarked 4 classifiers (Rule Baseline, Logistic Regression, **LightGBM**, 1D-CNN+GRU) on **311,383 windows from 61 real users** in **Microsoft GeoLife v1.3** using strict **5-fold Leave-One-User-Out CV (`GroupKFold`)** and 22 GPS-only features.
   - LightGBM achieved strong overall **PR-AUC `0.9456`** (and CNN+GRU hit `4.3 us` latency).
   - **HOWEVER**, per-mode breakdown at a strict 1% false-positive rate showed **city buses only reached `31.04%` recall** while **walking triggered `1.21%` false positives** (`0.64%` cycling)—plus synthetic GPS spoofing tests missed `0%–48%` of offset replays, and `ml/data/app_traces/` currently holds **0 real phone accelerometer+GPS logs**.
   - **Engineering Decision:** Reject black-box GPS bans so honest runners are never wrongly banned! Keep **deterministic kinematics** in `detector.go` (`running: 25 km/h`, `walking: 10 km/h`, `cycling: 50 km/h` instant limits + `is_mocked` flag), while accelerometer capture stays local (`25 Hz -> 10s` windows of `cadence_spm`, `motion_energy`, `cadence_confidence`, immediately wiped via `_currentSamples.clear()`).
2. **On-Device Calorie Surrogate (`CalorieModelEngine`, `605.5 KB`, SHA-256 `d00dfa74...`):**
   - Standard fitness formula (`distance * mass * 1.036`) fails badly on steep hills and stops (`3.518 kcal/min` MAE).
   - Trained monotone LightGBM quantile trees (**`[P10, P50, P90]`**, `monotone_constraints = [1, 1, 1, 0, 1]`) on `120,000` noisy physiological ACSM + Minetti (grade) + Mifflin-St Jeor (RMR) samples with CQR calibration.
   - Cut error by **`78.3%`** to **`0.764 kcal/min` MAE** on **17,898 test records** (bias `-0.001 kcal/min`), guaranteed non-crossing bounds `RMR <= P10 <= P50 <= P90`, and **`83.35%`** empirical `[P10, P90]` coverage vs `80.0%` target.
3. **On-Device Tactical Guardian (`TacticalAiEngine`, `1.51 MB`, `72,710` params, SHA-256 `02a828d0...`):**
   - Residual PyTorch MLP trained 100 epochs on NVIDIA RTX 5070 CUDA across `100,000` game-telemetry scenarios (`best_val_loss = 7.67e-6`), outputting adaptive incursion sprint speeds (`0.0043 m/s` MAE) and crate/ghost multipliers (`0.0002` MAE).

---

## 5. High-Yield Viva Questions & Ready Answers

### Part A — Basic Architecture & Engineering Questions
- **Q1. Why use Go (`chi/v5`) for the backend instead of Python/FastAPI or Node.js?**  
  **A:** Our backend handles concurrent GeoJSON polygon submissions, WebSocket viewport broadcasting (`singleflight`), rate limiting, and PostGIS queries. Go compiles to a single fast binary, uses lightweight goroutines for WebSockets without GIL bottlenecks, and keeps JSON + HTTP middleware latency predictable under concurrent load.
- **Q2. Why does the client run `Clipper2` AND the backend run PostGIS? Isn't that duplicate work?**  
  **A:** No—they have totally different jobs! Client `Clipper2` gives the runner instant, zero-lag polygon previews offline in the field. Server PostGIS is the **source of truth**: it clips against *other* players' shielded zones inside an atomic DB transaction lock (`pg_advisory_xact_lock`) because a phone never has global atomic visibility of simultaneous rivals.
- **Q3. How do you guarantee a run isn't credited twice if the internet disconnects right as the server replies?**  
  **A:** Every finished workout generates a unique client UUID sent in the **`Idempotency-Key`** header. Postgres stores `UNIQUE(uid, idem)`. Retrying the exact same run returns the original cached `201` result cleanly (returning `409 Conflict` if another user tries to reuse that key).
- **Q4. How is your UI optimized so it stays smooth at 60 FPS on mid-range phones?**  
  **A:** We removed heavy `BackdropFilter` (`sigma = 20`) blurs over live OpenStreetMap tiles, decimated mini-map polygons by `> 95%` via Ramer-Douglas-Peucker (`O(N_v log N_v)`), kept Kalman/ZUPT `O(1)` per 1 Hz GPS fix, tuned the `AppIntroGate` splash curve cleanly to `2200 ms`, and verified zero `RenderFlex` overflows even at **`2.0x`** accessibility text scaling.

### Part B — Database, Concurrency & Spatial Logic Questions
- **Q5. Why use `pg_advisory_xact_lock` instead of Redis Redlock or Optimistic Concurrency Control (OCC)?**  
  **A:** OCC computes expensive PostGIS polygon intersections first and aborts conflicting transactions, wasting CPU under load. External locks like Redlock need a separate Redis server and risk lease expiry issues if a server pauses. PostgreSQL's `pg_advisory_xact_lock` runs inside the DB engine itself with zero extra servers and releases automatically on `COMMIT` or `ROLLBACK`.
- **Q6. What is a `GiST` index in PostGIS and why do we need `EPSG:4326`?**  
  **A:** `EPSG:4326` is standard WGS84 GPS latitude/longitude coordinates. A `GiST` (Generalized Search Tree / R-tree) index builds bounding-box trees over geometries so Postgres checks only nearby overlapping polygons (`O(log M + k)`) instead of scanning every user row in the entire database.
- **Q7. Why subtract shielded rival areas BEFORE calling `ST_Union` on the runner's polygon?**  
  **A:** Subtracting shielded rivals first (`ST_Difference`) ensures a player can never swallow or overwrite protected rival ground during the `120-minute` cooldown shield, preserving strict mutual exclusivity (no two users ever own the same square meter).

### Part C — Signal Filtering, Offline Storage & AI/ML Questions
- **Q8. What happens if GPS freezes at a traffic light or drops inside a tunnel?**  
  **A:** At traffic lights (`< 1.2 km/h`), **ZUPT** freezes distance accumulation completely (turning `+728 m` desk drift to `0.0 m`) and `AutoPauseEngine` pauses below `2.5 km/h` after 3s. Inside tunnels, any GPS gap **`> 15.0 s`** splits the track cleanly so the app never draws fake straight-line polygons across buildings.
- **Q9. What is `GroupKFold` (LOUO-CV) and why did we use it on GeoLife v1.3?**  
  **A:** Leave-One-User-Out CV puts all windows from a given person exclusively into either train or test. Without it, a model memorizes one person's walking speed/location and cheats on accuracy. Strict LOUO-CV proved honest metrics (`0.9456` PR-AUC, `31.04%` bus recall).
- **Q10. Why does `BoxQuarantineService` NEVER call `deleteBoxFromDisk()`?**  
  **A:** On Android, OS updates or KeyStore resets can make an encrypted Hive box unreadable at startup. Calling `deleteBoxFromDisk()` permanently destroys an athlete's unsynced workout history. Instead, `BoxQuarantineService` safely moves corrupted `.hive`/`.lock` files to a timestamped recovery folder and alerts the user.

---

## 6. Tough Teacher Counter-Questions & Trap Follow-Ups!

Teachers love testing whether you *truly* understand trade-offs instead of blindly reciting buzzwords. Prepare these **10 counter-questions**:

### Counter-Question 1 (AI&ML HOD Special):
> **Teacher:** *"Wait a second—you are CSE (AI&ML) students, yet you just told me your server ML anti-cheat model (`ENABLE_CADENCE_MODEL`) is turned OFF by default! So what happens if I ask where your actual ML works?"*  
**Smart Reply:** "Sir/Ma'am, turning off automated server ML bans is actually our most responsible ML finding—not an omission. In our 311,383-window GeoLife evaluation using strict `GroupKFold` cross-validation, even LightGBM with `0.9456` PR-AUC missed 69% of slow city buses at 1% FPR and falsely flagged 1.21% of walkers. Deploying that blindly would ban honest athletes. Instead, we proved empirically why deterministic kinematic bounds protect users until `>= 30` real phone IMU+GPS traces are collected, AND our **two production ML systems run live on-device**: the monotone LightGBM `[P10, P50, P90]` calorie predictor (cutting error by 78.3%) and the 72,710-parameter `TacticalGuardianNet` PyTorch engine."

### Counter-Question 2 (Database & Scalability Trap):
> **Teacher:** *"You used a global `pg_advisory_xact_lock` in Postgres! If 10,000 runners finish at the same second across India, everyone queues behind ONE single lock! Isn't that a terrible bottleneck?"*  
**Smart Reply:** "That is a very valid point, Sir/Ma'am. Right now, at Minor Project-I scale, one global transaction lock takes only a few milliseconds per PostGIS `GiST`-indexed query and guarantees zero multi-lock deadlocks when two giant polygons overlap across city grids. In our architecture evolution section, scaling to national traffic simply replaces that single integer key with **region/geohash-bucketed advisory locks sorted cleanly in canonical order** (e.g., locking city cell hashes in ascending order) so Delhi and Mumbai never block each other while still preventing deadlocks."

### Counter-Question 3 (Synthetic Training Data Challenge):
> **Teacher:** *"Look at your report—your calorie LightGBM trained on 120,000 ACSM/Minetti samples and your PyTorch Tactical Net trained on 100,000 synthetic points. Didn't your ML just memorize mathematical formulas you already had?"*  
**Smart Reply:** "Yes, Sir/Ma'am—we honestly disclose both as **smooth surrogate models**, not clinical VO2 trials. The benefit for calories isn't discovering new biology; it's three practical ML gains: (1) replacing naive flat calories (`3.518` MAE) with monotone gradient-aware trees (`0.764` MAE), (2) modeling realistic mobile GPS noise via Conformalized Quantile Regression (`[P10, P50, P90]` hitting 83.35% empirical coverage), and (3) compiling everything into tiny offline JSON models (`605.5 KB` / `1.51 MB`) with verified SHA-256 hashes and zero PyTorch/native runtime dependency on mobile. Real metabolic cart and heart-rate calibration is explicitly marked as future work."

### Counter-Question 4 (Privacy Contradiction Trap):
> **Teacher:** *"You claim strict home privacy with 50–2000 m exclusion zones—yet you also say territory polygons are public on the map! Can't an attacker just look around the edge of my territory polygon to find my house?"*  
**Smart Reply:** "We analyzed that exact trade-off in `docs/PRIVACY.md`. First, a 2D claimed territory is a public game state—if it turned invisible inside a privacy circle, players could sit inside unattackable ghost fortresses! Second, what reveals your home address and daily routine is the **start/end origin point, timestamp, street-by-street path, and live WebSocket dot**. So Territory Runner separates the two: polygons remain visible as public game turf, while GPX exports, friend feed paths (`geo.MaskPath`), and real-time WebSocket dots are completely dropped whenever inside your exclusion circle—along with 25m grid snapping and a 5-second WS delay."

### Counter-Question 5 (Security / Rooted Phone Hack Trap):
> **Teacher:** *"What stops a hacker from rooting Android, editing your Flutter `polygon_enclosure_engine.dart` or body weight, or sending fake `is_mocked = false` flags?"*  
**Smart Reply:** "Zero server authority rests on the client, Sir/Ma'am. Even if someone hacks Flutter or fakes weight, weight stays purely local and never affects XP, territory, or leagues. For spoofing, `Clipper2` output on the phone is never trusted by Go—the client only uploads GPS waypoints (`timestamp, lat, lon, acc`), and Go recomputes loops (`ST_MakeValid`), subtracts shielded rivals, checks activity speed caps (`25/10/50 km/h`), verifies Firebase RS256 tokens, and enforces rate limits and `Idempotency-Key` uniqueness. Simulated runs always return `400 SIMULATED_RUN_REJECTED`."

### Counter-Question 6 (No-Leakage ML Verification Trap):
> **Teacher:** *"How do we know your `0.9456` PR-AUC on GeoLife didn't cheat by putting random 10-second windows from the SAME person in both training and test splits?"*  
**Smart Reply:** "That exact mistake—user leakage—inflates naive GPS benchmarks! That is why we specifically used **5-fold Leave-One-User-Out cross-validation (`GroupKFold`) grouped by GeoLife User ID** (`61` users total) and computed 1,000 bootstrap iterations for 95% confidence intervals (`[0.942, 0.949]`). We also explicitly excluded accelerometer features in GeoLife benchmarking because GeoLife has no IMU sensors."

### Counter-Question 7 (OpenStreetMap Legal / Caching Counter):
> **Teacher:** *"Your UI has an `OfflineMapsSheet` (`offline_maps_sheet.dart`) to cache map tiles! Doesn't OpenStreetMap ban bulk map downloading in Flutter apps?"*  
**Smart Reply:** "Yes, OSM strictly prohibits bulk tile scraping! If you check `AppConstants.allowTilePrefetch` in `constants.dart` and `test/tile_compliance_test.dart`, **bulk prefetching is disabled by default (`false`)**. Only tiles actually viewed during active panning/running are cached locally with a mandatory 7-day retention (`minTileCacheDays = 7`, `If-Modified-Since`), our identifiable app `User-Agent`, zero user tracking attached to tile fetches, and visible `© OpenStreetMap contributors` attribution."

### Counter-Question 8 (Architecture / Duplication Trap):
> **Teacher:** *"Wait—why maintain both `postgres.go` SQL spatial queries AND a separate `memory.go` engine in Go? Doesn't dual code risk bugs going out of sync?"*  
**Smart Reply:** "That risk is real, which is why we enforce parity in two ways: first, both implementations consume the exact same **`test_fixtures/`** (`17` shared JSON contracts verified identically by Dart and Go); second, `handlers_test.go`, `e2e_run_test.go`, and CI run the full API test suite against **`memory.go`** cleanly on developer machines without Docker, while our GitHub Actions CI runs `postgres_test.go` against a live PostGIS 3.4 container."

### Counter-Question 9 (Skipped Biometrics & Fairness):
> **Teacher:** *"What if an athlete clicks 'Skip for now' on the height/weight onboarding screen—does calorie estimation crash or block them from running?"*  
**Smart Reply:** "Neither, Sir/Ma'am. Under India's DPDP Act 2023 and GDPR guidelines, consent must be optional and runs can never be gated on body measurements. If skipped, `CalorieModelEngine` cleanly substitutes standard reference adult values (`70 kg`, `170 cm`, `age 30`, neutral gender) and labels calories as average-adult estimates. If entered, metrics stay solely in `SharedPreferences` and can be wiped anytime."

### Counter-Question 10 (Honest Gaps & Testing Depth):
> **Teacher:** *"What parts of your system were NOT verified on real hardware or live production containers right now?"*  
**Smart Reply:** "We stay completely transparent about three boundaries: (1) local Windows tests ran Go's 11 packages against hermetic memory stores rather than local Docker Desktop (PostGIS container integration runs in Linux CI); (2) `ml/data/app_traces/` currently holds zero real outdoor phone IMU+GPS logs, keeping Tier 2 cadence gating disabled until `>= 30` traces arrive; and (3) calorie/tactical ML used synthetic domain equations rather than clinical VO2 trials or long-term 120 Hz outdoor frame profiling."

---

## 7. Quick-Glance Numbers Card (Memorize These Exact Verified Facts!)

- **Code & Build Proof (Re-Verified):** `804 / 804` Flutter tests passing | `0` analyze warnings | `382` formatted Dart files (`0` changed) | `11 / 11` Go tested packages pass | `17` shared JSON parity fixtures (`< 0.5%` area delta) | `72.59 MB` R8 release APK (`targetSdk 36`).
- **Database:** PostgreSQL `16` + PostGIS `3.4`, **`18` SQL migrations**, `EPSG:4326`, `GiST(geom)` index, `pg_advisory_xact_lock`, `120 min` shield, `-15.0 pts/day` decay, `25 m²` min XP trigger, `10,000 XP/day` cap.
- **Signal & Offline:** Accuracy limit `30.0 m`, Auto-Pause `< 2.5` / `>= 3.0 km/h` (`10s` grace), ZUPT `< 1.2 km/h` (`+728 m -> 0.0 m` drift fix), `15.0 s` gap split, `1400 ms` Hold-to-Finish, `2200 ms` startup splash, `2s–60s` backoff, `BoxQuarantineService` safe recovery.
- **ML Benchmarks:** GeoLife `311,383` windows / `61` users (`0.9456` LightGBM PR-AUC, `31.04%` bus recall @1%FPR); Calorie surrogate `605.5 KB` (`0.764` vs `3.518 kcal/min` MAE = `78.3%` error reduction, `83.35%` `[P10, P90]` coverage across `17,898` samples); `TacticalGuardianNet` `72,710` params (`1.51 MB`, `7.67e-6` val loss on RTX 5070).

---

## 8. Team Viva Role Split (3 Clear Roles for Ayush, Gurudutt & Avinash)

> **Golden Viva Rule:** Never say *"we all did everything."* Each member should state one clear primary ownership area, explain how it connects to the other two, and answer deep follow-up questions on that layer.

### Role Overview Table

| Team Member | Primary Viva Role | Core Modules Owned | Key Proof Numbers to Quote |
| :--- | :--- | :--- | :--- |
| **Ayush** | **Backend, Spatial DB & Concurrency Lead** | Go `chi/v5` API, PostgreSQL 16 + PostGIS 3.4 (`18` migrations), `pg_advisory_xact_lock`, `ST_Difference`/`ST_Union`, WebSocket `singleflight` hub, `memory.go` | `11 / 11` Go packages pass, `120 min` shield, `-15.0 pts/24h` decay, `25 m²` XP min, `10,000 XP/day` cap |
| **Gurudutt** | **Flutter UI, GPS Hygiene & Offline Storage Lead** | Flutter `3.47.3` UI (`Provider`, `2.0x` text scaling), `SpeedSmoothingPipeline`, `AutoPauseEngine`, `2D Kalman + ZUPT`, `Clipper2` preview, AES-256 Hive + `BoxQuarantineService`, OSM tile cache | `804 / 804` Flutter tests pass, `0` analyze warnings, `+728 m -> 0.0 m` drift cut, `< 0.5%` across `17` fixtures, `72.59 MB` APK |
| **Avinash** | **AI/ML, Anti-Cheat & Privacy Architecture Lead** | GeoLife v1.3 `GroupKFold` anti-cheat eval, `detector.go` physics ceilings, `CalorieModelEngine` (`LightGBM`), `TacticalGuardianNet` (`PyTorch`), 4-week balance sim, DPDP/GDPR privacy zones | `311,383` GeoLife windows (`0.9456` PR-AUC, `31.04%` bus recall), `0.764 kcal/min` MAE (`78.3%` cut), `72,710` params (`7.67e-6` val loss) |

---

### 1) Ayush — Backend, Spatial Database & Concurrency Lead
- **20-Second Intro:** *"Sir/Ma'am, I led the Go backend (`chi/v5`), the PostgreSQL 16 + PostGIS 3.4 spatial database, and real-time WebSocket synchronization. My focus was making sure two runners finishing overlapping loops at the same millisecond cannot steal shielded turf or farm XP twice."*
- **Must-Know Concepts:** `pg_advisory_xact_lock`, `ST_Difference` before `ST_Union`, `GiST(geom)` index (`EPSG:4326`), `Idempotency-Key` (`UNIQUE(uid, idem)`), lazy `-15.0 pts/24h` decay, `singleflight` WebSocket Geohash precision-6 hub, and `memory.go` hermetic store.
- **Likely Teacher Questions for Ayush:**
  1. *Why `pg_advisory_xact_lock` instead of Redis Redlock or Optimistic Locking?* -> Atomic inside DB, zero extra daemon, auto-releases on `COMMIT`/`ROLLBACK`, no wasted PostGIS retries.
  2. *How do you prevent double XP if the user's network drops and retries `POST /v1/runs`?* -> `Idempotency-Key` UUID returns cached `201` result (`409` on UID mismatch).
  3. *Why keep a separate `memory.go` store alongside PostGIS?* -> Enables fast zero-Docker local unit/API testing across `11` Go packages while CI runs full PostGIS container tests.

### 2) Gurudutt — Flutter App, GPS Signal Hygiene & Offline Storage Lead
- **20-Second Intro:** *"Sir/Ma'am, I led the Flutter mobile client, real-time GPS noise filtering, and encrypted offline storage. My focus was keeping the map smooth at 60 FPS, stopping stationary GPS drift at traffic lights, and ensuring unsynced runs are never lost even without internet."*
- **Must-Know Concepts:** Azimuthal tangent projection + Shoelace formula (`polygon_enclosure_engine.dart` parity with `shoelace.go`), `SpeedSmoothingPipeline` (`> 30 m` drop, `4s` filter), `AutoPauseEngine` (`< 2.5 / >= 3.0 km/h`, `10s` grace), `2D Kalman + ZUPT < 1.2 km/h`, `> 15s` tunnel split, `HiveAesCipher` + `BoxQuarantineService` (no `deleteBoxFromDisk`), `2s–60s` backoff, OSM `ALLOW_TILE_PREFETCH=false`.
- **Likely Teacher Questions for Gurudutt:**
  1. *Why use `Clipper2` on the phone if the server computes geometry anyway?* -> Instant offline loop preview without waiting for cellular network; server still remains the single authority.
  2. *What happens if an Android KeyStore reset corrupts an encrypted Hive box?* -> `BoxQuarantineService` moves `.hive`/`.lock` files to a timestamped recovery backup instead of deleting user runs.
  3. *How did you keep the map UI smooth and compliant with OpenStreetMap?* -> Removed `BackdropFilter` `sigma 20` over tiles, decimated mini-map polygons `> 95%` via RDP, disabled bulk tile prefetching, and enforced 7-day caching.

### 3) Avinash — AI/ML, Anti-Cheat Evaluation & Privacy-by-Design Lead
- **20-Second Intro:** *"Sir/Ma'am, I led the machine learning pipelines, anti-cheat benchmarking, and privacy-by-design architecture. I evaluated vehicle-detection classifiers on 311,383 GeoLife windows, built our on-device LightGBM calorie and PyTorch pacing models, and ensured sensitive body stats never leave the phone."*
- **Must-Know Concepts:** Why `GroupKFold` (LOUO-CV) prevents user leakage, why `ENABLE_CADENCE_MODEL=false` stays off until `>= 30` phone IMU traces exist (`31.04%` bus recall @1%FPR, `1.21%` walker false bans), deterministic limits in `detector.go` (`25/10/50 km/h` + `is_mocked`), monotone LightGBM quantile trees (`[P10, P50, P90]`, CQR `83.35%` coverage), `TacticalGuardianNet` (`72,710` params), and DPDP/GDPR privacy (`50–2000 m` privacy zones, `run_log_v1` local Ghost Runner).
- **Likely Teacher Questions for Avinash:**
  1. *If backend ML anti-cheat is disabled by default, where is the active AI in your project?* -> Two live on-device models: monotone LightGBM `[P10, P50, P90]` calorie engine (`78.3%` error reduction) and `TacticalGuardianNet` PyTorch network, plus proven `GroupKFold` evidence explaining why black-box GPS bans hurt fair runners.
  2. *Why train LightGBM on synthetic ACSM/Minetti samples instead of real metabolic trials?* -> Acts as an honest, fast, noise-aware surrogate (`605.5 KB` JSON) providing calibrated `[P10, P90]` intervals with zero native library bloat; VO2/HR trials are scoped for future work.
  3. *How do privacy zones protect home addresses if territory polygons are public?* -> Public polygons preserve fair gameplay, while GPS tracks, GPX exports, friend feed paths (`geo.MaskPath`), and live WebSocket presence are completely stripped inside `50–2000 m` zones.

