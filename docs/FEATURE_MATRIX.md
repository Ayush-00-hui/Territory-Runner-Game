# Territory Runner - User-Facing Feature Matrix

**Branch**: `premium-final`  
**Date**: November 2026  
**Auditors**: Antigravity Senior Engineering Team  
**Verification Level**: Evidence-only (Unit/Widget Tests, Golden Fixtures, Command Outputs, Manual Steps)

---

## Status Legend
- **Working**: Fully functional with passing automated test evidence and matching specifications.
- **Partial**: Functional in primary user paths, but contains verified edge-case bugs, parity drift, or leaks identified during audit.
- **Broken**: Core functionality fails, crashes, or blocks user progression.
- **NOT RUN**: Requires specific hardware/environment unavailable in this session (e.g. physical device frame timing, Docker PostGIS daemon).

---

## Feature Matrix

| # | Feature | Status | Verified Evidence (Test Name / CLI Output / Manual Audit) | Known Limitations & Audit Findings |
|:---|:---|:---:|:---|:---|
| 1 | **Run** | **Working** | `test/e2e_full_run_lifecycle_test.dart` (Passed), `test/start_run_baseline_test.dart` (Passed), `test/live_run_experience_test.dart` (Passed) | Resumed recovered runs skip sensor activation and wakelock (`P1-22`). |
| 2 | **Countdown** | **Working** | `test/run_start_countdown_test.dart` (Passed, 6/6 tests), `test/calm_ux_g5_test.dart` (Passed) | `CountdownAudioService` potential race on rapid initialization (`P1-04`). |
| 3 | **Loop Capture** | **Partial** | `test/polygon_enclosure_test.dart` (Passed), `test/golden_fixtures_test.dart` (Passed, 15 scenarios), `backend/internal/geo` (Passed) | Server credits raw loop area instead of net new area (`P0-01`); lacks thin loop check (`P0-07`) and collinear spur trimming (`P0-06`). |
| 4 | **Lasso** | **Working** | `test/tactical_gameplay_test.dart` (Passed), `test/polygon_enclosure_test.dart` (Passed) | Segments < 3.5m can trigger false collinear classification due to degree epsilon (`P0-17`). |
| 5 | **Shield** | **Partial** | `test/territory_shield_test.dart` (Passed), `test/territory_clipper_test.dart` (Passed) | Overlapping candidate loops are not pre-clipped by shielded rival geometries in database (`P0-02`), allowing dual ownership. |
| 6 | **Decay** | **Partial** | `test/territory_decay_test.dart` (Passed), `backend/internal/store` (Passed) | Hourly decay job unconditionally overwrites `last_decayed_at = NOW()`, permanently blocking 232-hour territory despawn (`P0-20`). |
| 7 | **Claim Planner** | **Working** | `test/claim_planner_test.dart` (Passed, 5/5 tests), `test/route_loop_synthesizer_test.dart` (Passed) | Subtitle text in sheet header unwrapped on 320dp viewports (`P1-27`). |
| 8 | **Saved / Planned Routes** | **Working** | `test/saved_loop_test.dart` (Passed, 6/6 tests), `test/route_engine_benchmark_test.dart` (Passed) | `SavedLoopsSheet._deleteLoop` missing `mounted` check after async delete (`P1-04`). |
| 9 | **Ghost Runner** | **Working** | `test/ghost_runner_test.dart` (Passed, 6/6 tests) | `MapRunController` omits `ghostTelemetryNotifier` and `ghostLocationNotifier` from `dispose()` (`P1-07`). |
| 10 | **Intervals** | **Working** | `test/interval_workout_test.dart` (Passed, 6/6 tests) | Audio cue generators write relative paths outside repo root (`P2-04`). |
| 11 | **Auto-Pause** | **Working** | `test/auto_pause_start_prevention_test.dart` (Passed, 6/6 tests) | Visual indicator can overlap simulation badge on compact 320dp screens (`P1-27`). |
| 12 | **SOS (Safety Siren & SMS)** | **Partial** | `test/calm_ux_g5_test.dart` (Passed, SafetyService tests) | Android release manifest missing `<queries>` for `tel:`/`sms:` (`P0-12`), causing `canLaunchUrl` to return false on Android 11+; audio siren permanently locks on error (`P1-30`). |
| 13 | **Privacy Zones** | **Partial** | `test/privacy_and_export_test.dart` (Passed), `test/websocket_privacy_and_scale_test.dart` (Passed) | `PrivacyZoneService.loadZones()` startup race where unredacted coordinates can be exported if invoked immediately (`P1-04`). |
| 14 | **Live Visibility** | **Working** | `test/websocket_auth_and_visibility_test.dart` (Passed), `test/live_rival_presence_test.dart` (Passed) | `LiveVisibilitySheet` overflows vertically on short screens (`P1-26`). |
| 15 | **Friends** | **Partial** | `test/add_friend_identity_test.dart` (Passed), `test/phase_4_social_duels_test.dart` (Passed) | Unique constraint blocks re-request after friend request was previously declined (`P1-18`). |
| 16 | **Duels** | **Partial** | `test/phase_4_social_duels_test.dart` (Passed, 8/8 tests) | `UpdateDuelProgress` runs outside transaction; `CreateDuel` does not populate status or usernames in Go response (`P0-19`, `P1-19`). |
| 17 | **League** | **Partial** | `test/weekly_league_test.dart` (Passed, 7/7 tests) | Standings sum raw `area_claimed` rather than net gained area (`P0-01`). |
| 18 | **Season** | **Partial** | `test/crew_season_test.dart` (Passed, 8/8 tests) | Flagged runs advance season distance (`P1-21`); raw area credited. |
| 19 | **Crew** | **Partial** | `test/runner_crew_view_test.dart` (Passed), `test/crew_season_test.dart` (Passed) | `CreateCrew` treats join code collision as name collision (`P1-20`); creator account deletion triggers CASCADE in Postgres vs orphan in memory (`P1-13`). |
| 20 | **Avatar & Wardrobe** | **Working** | `test/avatar_and_wardrobe_test.dart` (Passed, 10/10 tests) | Wardrobe sheet requires profile-mode frame time profiling (`NOT RUN: phone profile mode needed`). |
| 21 | **Calories** | **Partial** | `test/calorie_estimation_test.dart` (Passed), `test/calorie_model_engine_test.dart` (Passed), `test/calorie_engine_service_test.dart` (Passed) | Division by zero in `estimatePhysiologicalCalories` when speed is 0 (`P0-16`); segment burn rate uncalibrated (`P1-04`). |
| 22 | **Steps** | **Working** | `test/steps_estimate_test.dart` (Passed), `test/motion_sensor_step_detector_test.dart` (Passed) | Real hardware step sensor verification requires physical phone (`NOT RUN: physical sensor test`). |
| 23 | **Elevation & Splits** | **Partial** | `test/elevation_splits_test.dart` (Passed), `test/elevation_incline_service_test.dart` (Passed), `test/auto_lap_test.dart` (Passed) | Multi-km GPS gap turns into one giant split and misaligns subsequent splits (`P1-28`); barometer pipeline hardcodes dt=1.0 (`P1-04`). |
| 24 | **Run Log & History** | **Partial** | `test/run_log_test.dart` (Passed), `test/history_profile_responsive_test.dart` (Passed) | Simulated runs pollute personal records and streaks (`P1-21`); 'Start run' button dead in empty state (`P1-23`). |
| 25 | **Share Card & Gallery Save** | **Working** | `test/run_summary_share_history_test.dart` (Passed, 8/8 tests) | Share card modal overflows vertically on short screens (`P1-26`). |
| 26 | **Offline Queue & Recovery** | **Partial** | `test/sync_queue_test.dart` (Passed), `test/run_recovery_service_test.dart` (Passed) | HTTP 202 Accepted triggers infinite retry loop (`P0-13`); Hive delete on encryption error destroys data (`P0-09`). |
| 27 | **Push Notifications** | **Partial** | `test/notification_service_test.dart` (Passed), `test/land_reminders_test.dart` (Passed) | Stream subscriptions never cancelled (`P1-06`); format string bug in `fcm.go` (`P1-04`). |
| 28 | **Onboarding & Permissions** | **Partial** | `test/phase_6_onboarding_and_auth_test.dart` (Passed) | Release `AndroidManifest.xml` missing `INTERNET` permission (`P0-11`). |
| 29 | **Settings** | **Working** | `test/app_preferences_test.dart` (Passed, 12/12 tests) | Timezone sent as abbreviation rather than IANA identifier (`P1-15`); version rendered as 'vv1.0.0 (1)' (`P1-25`). |
| 30 | **Theme** | **Working** | `test/appearance_theme_test.dart` (Passed), `test/moss_color_system_test.dart` (Passed), `test/wcag_contrast_test.dart` (Passed), `test/token_enforcement_test.dart` (Passed) | 4 Switch widgets use deprecated `activeColor` (`P1-03`). |

---

## Non-Executable & Environmental Verification (NOT RUN)

The following verifications cannot be executed within the Windows CLI sandbox:
1. **Physical Device Profile Frame Timings (Phase 2)**:
   - Cold start, tab switch latency, and raster/build times at p50/p95 require a physical Android device (`SM G990B2` Samsung Galaxy S21 FE) attached via ADB in `profile` mode running Flutter DevTools.
   - Status: **NOT RUN: Physical Android device required for profile-mode timeline traces.**
2. **Postgres Integration Tests with Docker PostGIS**:
   - `cd backend; go test -tags=integration ./...` requires a running Docker daemon (`npipe:////./pipe/dockerDesktopLinuxEngine` is not active on host).
   - Status: **NOT RUN: Docker Desktop daemon is not running on host.**
3. **Hardware Sensor Tests (Barometer, Physical Pedometer, GPS Hardware)**:
   - Real sensor hardware streams require a live running device outdoors.
   - Status: **NOT RUN: Sensor hardware execution requires physical device.**
