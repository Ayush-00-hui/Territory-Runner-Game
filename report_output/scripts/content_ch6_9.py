import os
from docx_helpers import (
    add_h1, add_h2, add_h3, add_body, add_bullet, add_numbered_item,
    add_code_block, add_styled_table, add_figure, add_paired_screenshots
)

ASSETS_DIR = os.path.join('report_output', 'assets')
FIGS_DIR = os.path.join('report_output', 'figures')


def build_chapters_6_to_9(doc):
    # =========================================================================
    # CHAPTER 6: VISUALIZATION, CASE STUDIES AND EMPIRICAL EVALUATION
    # =========================================================================
    add_h1(doc, 'CHAPTER 6: VISUALIZATION, CASE STUDIES AND EMPIRICAL EVALUATION', page_break_before=True)

    add_h2(doc, '6.1 Verification Environment and Hardware Testbed')
    add_body(
        doc,
        'We tested Territory Runner across three real setups rather than stopping at unit mocks: our GPU training '
        'workstation, automated Flutter and Go regression suites, an Android 17 emulator wired directly to the local '
        'Go server over ADB port reverse, and a physical Android 16 phone. Table 6.1 details each verification environment.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.1',
        title='Verified Hardware, Operating System and Software Verification Testbed',
        headers=['Environment Node', 'Hardware / Emulator Platform', 'OS & SDK Stack', 'Primary Verification Scope'],
        rows=[
            ['**Workstation & GPU**', 'ASUS TUF Gaming A16 + NVIDIA RTX 5070 Laptop GPU (8 GB)', 'Windows 11, Flutter `3.47.3`, Go `1.27.0`, Python `3.14.6`', '`flutter analyze`, `804` unit/widget tests, `11` Go packages, PyTorch CUDA training.'],
            ['**Android Emulator**', '`emulator-5554` (`sdk gphone16k x86_64`)', 'Android 17 (API 37), ADB port reverse `:8081`', '2.2s `AppIntroGate` motion, guest flow, OSM tiles, Run Tools sheet, live API sync.'],
            ['**Physical Handset**', 'Samsung `SM G990B2`', 'Android 16 (API 36), Wireless ADB `192.168.1.5`', 'Real screen density checks, outdoor theme legibility, release APK verification.'],
        ],
        col_ratios=[0.18, 0.27, 0.25, 0.30],
        font_size=9.5
    )

    add_h2(doc, '6.2 Calm Moss & Neutral Obsidian UI Design System')
    add_body(
        doc,
        'We wanted an interface that stays sharp under bright midday sunlight without burning OLED power during '
        'hour-long runs. Following our design specification (`docs/DESIGN.md`), every surface uses one focused accent: '
        'Calm Moss (`#A3C586` on dark backgrounds, `#46663A` on light surfaces) set against Neutral Obsidian (`#0D0F11`). '
        'Colored blurred glow shadows are disallowed across the widget tree and checked automatically by '
        '`test/design_system_lint_test.dart`, while live metrics render in tabular Inter typography so changing digits '
        'never jitter side to side.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.2',
        title='Calm Athletic Utility Typography and Design Token Matrix (lib/ui/theme/)',
        headers=['Token Role', 'Scale / Hex Specification', 'Font Weight / Rule', 'Where Used in App UI'],
        rows=[
            ['**Primary Accent & Canvas**', '`#A3C586` (Moss) / `#0D0F11` (Obsidian)', 'Single accent color', 'Active Run ring, Start Run CTA, selected bottom nav pill.'],
            ['**`displayHero` / `displayLarge`**', '`64 sp` / `44 sp` Inter', '`w700` + `tabularFigures()`', 'Low-power black AMOLED HUD and primary live distance/pace readout.'],
            ['**`titleLarge` / `titleMedium`**', '`22 sp` / `18 sp` Inter', '`w600` (1.25–1.30x height)', 'Screen headers (`Athlete Access`, `Run tools`) and Home card titles.'],
            ['**`bodyMedium` / `caption`**', '`13 sp` / `11 sp` Inter', '`w400` sentence-case copy', 'Daily quest descriptions, error modals, and `RUN-XXXXXX` subtitles.'],
            ['**Elevation & Hit Zones**', '`#33000000` neutral shadow, `48dp` box', 'No colored glow allowed', 'Enforced on all chips, sliders, and HUD controls for gloved taps.'],
        ],
        col_ratios=[0.24, 0.25, 0.22, 0.29],
        font_size=9.5
    )

    add_h2(doc, '6.3 Verified Application Screens from Live Android Testing')
    add_body(
        doc,
        'Figures 6.1 through 6.4 present real screenshots captured directly from our running Flutter client paired with the '
        'local Go development server, walking through startup reveal, sign-in, Home/Profile screens, OpenStreetMap HUD, '
        'and the Run Tools utility sheet.'
    )
    add_paired_screenshots(
        doc,
        fig_id='Figure 6.1',
        title='Application Startup and Onboarding: (a) 2200ms Calm Loop Reveal (AppIntroGate), (b) Athlete Access Gate',
        left_path=os.path.join(ASSETS_DIR, 'emu_intro.png'),
        right_path=os.path.join(ASSETS_DIR, 'emu_auth.png'),
        left_label='(a) AppIntroGate Smooth Loop Reveal (2200ms)',
        right_label='(b) Athlete Access (Google / Phone / Guest)',
        img_w=2.35
    )
    add_body(
        doc,
        'Right after Google sign-in or Guest access, the Home dashboard (Figure 6.2a) displays active Daily Quests, '
        'shortcuts into Structured Training Plans, and a 7-day bar summary without busy social noise. Opening the Profile '
        'tab (Figure 6.2b) shows the runner’s unique public ID (`RUN-C2E9Y9`), customizable wardrobe items unlocked via '
        'achievement tiers, streak badge, and Teams / League / Friends sub-tabs.'
    )
    add_paired_screenshots(
        doc,
        fig_id='Figure 6.2',
        title='Core Athlete Navigation: (a) Home Dashboard with Daily Quests & Plans, (b) Profile, Runner ID (RUN-C2E9Y9) & Leagues',
        left_path=os.path.join(ASSETS_DIR, 'emu_home_live.png'),
        right_path=os.path.join(ASSETS_DIR, 'emu_profile_live.png'),
        left_label='(a) Home Dashboard (Quests, Plans, Summary)',
        right_label='(b) Profile Hero, Avatar Gear & Tabs',
        img_w=2.35
    )
    add_body(
        doc,
        'Switching to the center Run tab renders live OpenStreetMap tiles underneath tabular pace, elapsed duration, '
        'calorie interval, and satellite accuracy chips (Figure 6.3a). Swiping up the Run Tools sheet (Figure 6.3b) '
        'opens Virtual Pacer, Run Goals, Ghost Runner, Workout Plan, Route Suggestions, Saved Loops, Low-Power Display, '
        'Offline Maps, Social & Duels, and Runner Loadout tools cleanly.'
    )
    add_paired_screenshots(
        doc,
        fig_id='Figure 6.3',
        title='Live Workout & Utilities: (a) Active OpenStreetMap HUD with Target & Telemetry, (b) Run Tools Modal Drawer',
        left_path=os.path.join(ASSETS_DIR, 'map_screen.png'),
        right_path=os.path.join(ASSETS_DIR, 'emu_tools_live.png'),
        left_label='(a) Active OpenStreetMap Run HUD',
        right_label='(b) Run Tools (Pacer, Loops, Explorer, Social)',
        img_w=2.35
    )
    add_body(
        doc,
        'Finally, Figure 6.4 places the idle Android 17 emulator map state (`Running`, `Walking`, and `Cycling` activity '
        'pills, 5 KM target progress bar, and acquisition chip) side by side with an active shoreline workout (`01:07`) '
        'showing the amber pause control, Emergency SOS trigger, and `Hold to finish` ring.'
    )
    add_paired_screenshots(
        doc,
        fig_id='Figure 6.4',
        title='Verified Live Emulator Cartography & Running Clock: (a) Idle Map & Citadel Markers, (b) Active Run Timer (01:07)',
        left_path=os.path.join(ASSETS_DIR, 'emu_map_live.png'),
        right_path=os.path.join(ASSETS_DIR, 'live_run.png'),
        left_label='(a) Live Map Screen & Modality Chips',
        right_label='(b) Active Timing HUD & SOS Safety Control',
        img_w=2.35
    )

    add_h2(doc, '6.4 UI Smoothness Engineering and Opening Reveal Refinement')
    add_body(
        doc,
        'While profiling frame timings on Android, we spotted four bottlenecks wasting GPU cycles and cleaned each up '
        'directly inside the Flutter tree:'
    )
    add_numbered_item(doc, 1, '**Removed Continuous `BackdropFilter` Blurs:** `ImageFilter.blur(sigmaX: 20, sigmaY: 20)` inside `main.dart` and `run_hud.dart` forced expensive full-screen `saveLayer` GPU passes on every scroll tick over OpenStreetMap tiles. Swapping those for high-opacity obsidian cards inside `RepaintBoundary` made scrolling crisp.')
    add_numbered_item(doc, 2, '**Slow and Smooth Opening Reveal (`2200 ms`):** Early reviewer notes pointed out that the initial splash loop flashed past too abruptly (`< 600 ms`). We extended `AppIntroGate` (`lib/ui/widgets/app_intro_animation.dart:49`) to `2200 ms` using `Curves.easeInOutCubic` for loop tracing and `Curves.easeOutCubic` for the crest reveal, while preserving instant tap-to-skip and `AppMotion.isReducedMotion` accessibility bypass.')
    add_numbered_item(doc, 3, '**RDP Vertex Decimation (`path_decimator.dart`):** Mini-map route thumbnails simplify polylines via Ramer-Douglas-Peucker before painting, shrinking canvas vertex counts by over `95%` on multi-kilometer tracks.')
    add_numbered_item(doc, 4, '**Timer & Tab Ticker Isolation:** Moving 1-second stopwatch redraws into focused `ValueNotifier` builders and pausing hidden tab tickers with `TickerMode` stopped off-screen background churn.')

    add_h2(doc, '6.5 Cross-Language Parity Validation Across 17 Golden Fixtures')
    add_body(
        doc,
        'To make sure mobile loop previews and server conquest decisions never drift apart, `test_fixtures/` maintains '
        '**17 shared JSON datasets** executed by both `flutter test` and `go test`. Table 6.3 summarizes key edge cases '
        'confirming area parity well inside `< 0.5%` divergence.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.3',
        title='Selected Cross-Language Golden Parity Fixture Outcomes (test_fixtures/)',
        headers=['Fixture File Name', 'Scenario Tested', 'Verified Outcome in Both Dart & Go'],
        rows=[
            ['`golden_valid_loop.json`', 'Clean 4-corner running loop with typical GPS noise', 'Loop closed automatically; Shoelace vs PostGIS delta `< 0.5%`.'],
            ['`golden_lasso_loop.json`', 'Approach stem intersecting earlier workout path', 'Self-intersection split cleanly; leading stem preserved.'],
            ['`golden_figure_8.json`', 'Double bowtie crossing mid-loop', 'Handled cleanly without generating corrupt self-intersecting rings.'],
            ['`golden_broken_gap.json`', 'Tunnel signal loss exceeding `15.0 s` threshold', 'Path split safely; blocked illegal chord across buildings.'],
            ['`golden_cycling_tiny_loop.json`', 'Small cycling track under `1,000 m2` / `150 m` floor', 'Rejected identically on both Dart preview and Go backend.'],
            ['`anomaly_vectors.json`', 'Teleport jump & implausible instant speed spikes', 'Rejected reliably (`ANOMALY_REJECTED`) inside `detector.go`.'],
        ],
        col_ratios=[0.30, 0.34, 0.36],
        font_size=9.5
    )

    add_h2(doc, '6.6 Measured Build, Static Analysis and Automated Test Results')
    add_body(
        doc,
        'All client and backend suites ran fresh on our final workspace commit. Note clearly that local Windows checks '
        'verified all `11` tested Go backend packages using hermetic memory stores because local Docker Desktop was stopped; '
        'full containerized PostgreSQL/PostGIS SQL tests (`postgres_test.go`) execute in Linux GitHub Actions CI.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.4',
        title='Reproducible Build, Formatting, Static Analysis and Test Verification Summary',
        headers=['Verification Check', 'Command Executed', 'Verified Observed Output'],
        rows=[
            ['**Dart Formatting**', '`dart format --output=none --set-exit-if-changed .`', '`Formatted 382 files (0 changed) in 6.46 seconds.`'],
            ['**Flutter Analyzer**', '`flutter analyze --fatal-warnings`', '`No issues found!` (completed cleanly in `72.5s`, zero warnings).'],
            ['**Flutter Test Suite**', '`flutter test --reporter compact`', '**804 / 804 tests passed** (`0` failures; unit, widget, parity, F1–F6).'],
            ['**Go Vet & Backend Tests**', '`cd backend; go vet ./...; go test -count=1 ./...`', '**11 / 11 tested packages passed** (hermetic store mode; `0` vet issues).'],
            ['**Android Release APK**', '`flutter build apk --release`', 'Built `app-release.apk` (**72.59 MB**, R8 minified, target API 36).'],
            ['**Live Docker PostGIS CI**', 'GitHub Actions Linux PostgreSQL 16 + PostGIS 3.4 service', 'Runs in CI workflow (not invoked locally on Windows).'],
        ],
        col_ratios=[0.22, 0.36, 0.42],
        font_size=9.5
    )

    add_h2(doc, '6.7 GeoLife LOUO-CV and Adversarial Anti-Cheat Evaluation')
    add_body(
        doc,
        'Tables 6.5 and 6.6 record our benchmark across **311,383 real-world GeoLife v1.3 windows spanning 61 subjects** '
        '(`ml/reports/eval.md`) evaluated with 22 GPS kinematic features and 1,000 bootstrap iterations, alongside real '
        'Precision-Recall, Calibration Reliability, and Confusion Matrix plots (Figures 6.5–6.7).'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.5',
        title='GPS-Only Anti-Cheat Model Comparison Across 5-Fold Leave-One-User-Out Cross-Validation',
        headers=['Model Architecture', 'PR-AUC (95% CI)', 'Recall @ 1% FPR', 'Recall @ 5% FPR', 'ECE Score', 'Latency'],
        rows=[
            ['**Rule Baseline**', '0.9129 `[0.9082, 0.9170]`', '39.17%', '53.61%', '0.1285', '26.2 us'],
            ['**Logistic Regression**', '0.9377 `[0.9339, 0.9412]`', '47.18%', '79.37%', '0.0493', '24.4 us'],
            ['**LightGBM (GPS-Only)**', '**0.9456** `[0.9421, 0.9488]`', '**55.36%**', '**81.20%**', '**0.0352**', '8.9 us'],
            ['**1D-CNN + GRU**', '0.9361 `[0.9324, 0.9395]`', '52.85%', '79.14%', '0.0378', '**4.3 us**'],
        ],
        col_ratios=[0.22, 0.25, 0.14, 0.14, 0.12, 0.13],
        font_size=9.5
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.6',
        title='Synthetic Adversarial Spoof Detection Stress Test (1,200 Held-Out Attack Windows)',
        headers=['Adversarial Attack Vector', 'Rule Baseline', 'Logistic Reg.', 'LightGBM', '1D-CNN + GRU'],
        rows=[
            ['**Sparse Sampling (`median dt > 5s`)**', '100.0%', '52.0%', '100.0%', '100.0%'],
            ['**Speed-Field Spoofing (`delta = 50–85 km/h`)**', '100.0%', '96.0%', '44.0%', '100.0%'],
            ['**Timestamp Stretch / Teleportation**', '48.0%', '0.0%', '48.0%', '28.0%'],
            ['**Geographic Offset Replay Attack**', '50.0%', '0.0%', '0.0%', '0.0%'],
            ['**Mean Across All 1,200 Windows**', '**74.5%**', '37.0%', '48.0%', '57.0%'],
        ],
        col_ratios=[0.36, 0.16, 0.16, 0.16, 0.16],
        font_size=9.5
    )
    add_figure(
        doc,
        fig_id='Figure 6.5',
        title='GPS-Only Anti-Cheat Precision-Recall Curves Across LOUO-CV Folds (ml/reports/figures/pr_curves.png)',
        img_path=os.path.join(ASSETS_DIR, 'pr_curves.png'),
        width_in=5.4
    )
    add_figure(
        doc,
        fig_id='Figure 6.6',
        title='Model Probability Calibration Reliability Diagram (ml/reports/figures/calibration_curves.png)',
        img_path=os.path.join(ASSETS_DIR, 'calibration_curves.png'),
        width_in=5.4
    )
    add_figure(
        doc,
        fig_id='Figure 6.7',
        title='Confusion Matrices Evaluated at the 1% False-Positive Operating Threshold (ml/reports/figures/confusion_matrices.png)',
        img_path=os.path.join(ASSETS_DIR, 'confusion_matrices.png'),
        width_in=5.6
    )
    add_body(
        doc,
        'Looking closely at Figures 6.5 through 6.7 shows why pure-GPS classifiers must not trigger automated server bans '
        'by themselves. At the 1% false-positive budget, LightGBM detected `92.80%` of high-speed rail trips (`0.00%` FPR on '
        'real runs), yet stop-and-go city buses scored only `31.04%` recall and cars `65.46%`, while `walk` experienced a '
        '`1.21%` false-positive rate and `bike` hit `0.64%` FPR. In dense urban traffic between `10` and `25 km/h`, bus motion '
        'traces look remarkably similar to rapid sprinting and recreational cycling.'
    )

    add_h2(doc, '6.8 Calorie Surrogate Evaluation and 4-Week Economy Simulation')
    add_body(
        doc,
        'Evaluated against noisy ACSM/Minetti reference data (`ml/calories/report.md`), the monotone LightGBM P50 model '
        'reached an overall **MAE of 0.764 kcal/min** vs. **3.518 kcal/min** for the flat distance baseline (`78.3%` overall MAE '
        'drop, `-0.001 kcal/min` bias), while `[P10, P90]` intervals captured **83.35%** of test samples against an `80.0%` target (Table 6.7, Figure 6.8).'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.7',
        title='Stratified Calorie Burn Rate MAE (kcal/min): LightGBM Surrogate P50 vs. Flat Factor Baseline',
        headers=['Condition Stratum', 'Samples (N)', 'Surrogate MAE', 'Flat Baseline MAE', 'Error Reduction'],
        rows=[
            ['**Walk (`0.5–6.5 km/h`)**', '5,608', '`0.524`', '`2.536`', '**79.3%**'],
            ['**Jog (`6.5–10 km/h`)**', '3,525', '`0.688`', '`3.669`', '**81.2%**'],
            ['**Run (`10–15 km/h`)**', '4,780', '`0.896`', '`5.332`', '**83.2%**'],
            ['**Fast (`> 15 km/h`)**', '2,555', '`1.316`', '`4.039`', '**67.4%**'],
            ['**Steep Ascent (`> +6%`)**', '4,478', '`0.904`', '`6.000`', '**84.9%**'],
            ['**Steep Descent (`< -6%`)**', '4,550', '`0.624`', '`4.713`', '**86.8%**'],
            ['**Global All Strata**', '17,898 (Test)', '**`0.764`**', '`3.518`', '**78.3%**'],
        ],
        col_ratios=[0.26, 0.16, 0.18, 0.20, 0.20],
        font_size=9.5
    )
    add_figure(
        doc,
        fig_id='Figure 6.8',
        title='Stratified Energy Expenditure Error Comparison Across Speed and Slope Regimes (calorie_meta.json)',
        img_path=os.path.join(FIGS_DIR, 'fig_6_8_calorie_benchmarks.png'),
        width_in=6.0
    )
    add_body(
        doc,
        'Executing `scripts/balance_simulation.py` over four simulated weeks checks progression fairness across player habits '
        '(Table 6.8 and Figure 6.9). Heavy Power athletes remain paced below the `10,000 XP/day` cap (`28,790 XP` Week 1), while '
        'neglected borders decay at `-15%/day` so Casual and Daily runners can contest stale edges rather than facing permanently locked maps.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 6.8',
        title='Verified Four-Week Economy and Balance Simulation Across Three Athlete Archetypes',
        headers=['Athlete Profile', 'Week 1 Net+Stolen', 'Week 4 Owned Area', 'Week 4 Level', 'Week 4 Avg Strength'],
        rows=[
            ['**Casual** (`2 runs/wk, 3.5 km`)', '`25,750 m2`', '`82,507 m2`', 'Level 6', '`3.2%` (Contestable)'],
            ['**Daily** (`5 runs/wk, 6.0 km`)', '`163,750 m2`', '`541,964 m2`', 'Level 16', '`0.0%` on stale edges'],
            ['**Power** (`7 runs/wk, 12.0 km`)', '`534,000 m2`', '`1,648,607 m2`', 'Level 30', '`8.1%` (Decay pressure)'],
        ],
        col_ratios=[0.26, 0.18, 0.20, 0.16, 0.20],
        font_size=9.5
    )
    add_figure(
        doc,
        fig_id='Figure 6.9',
        title='Four-Week Progression of Cumulative Owned Territory Area and Average Strength Decay',
        img_path=os.path.join(FIGS_DIR, 'fig_6_9_economy_sim.png'),
        width_in=6.0
    )

    add_h2(doc, '6.9 Accessibility, 2.0x Text Scaling and Reduced-Motion Checks')
    add_body(
        doc,
        'Widget layout checks inside `test/text_scale_overflow_test.dart` inflate Home, Run HUD, Run Summary, History, and Split '
        'views using `TextScaler.linear(2.0)` inside a tight `390x844` frame with zero `RenderFlex` overflows. When OS accessibility '
        'enables `MediaQuery.disableAnimations`, `AppMotion.duration()` cleanly collapses transition timers to `Duration.zero`.'
    )

    # =========================================================================
    # CHAPTER 7: DEPLOYMENT INFRASTRUCTURE AND SPECIFICATIONS
    # =========================================================================
    add_h1(doc, 'CHAPTER 7: DEPLOYMENT INFRASTRUCTURE AND SPECIFICATIONS', page_break_before=True)

    add_h2(doc, '7.1 Server Compute and Spatial Database Sizing (Table 7.1)')
    add_body(
        doc,
        'Because PostGIS geometric updates (`ST_Difference`, `ST_Union`, `ST_MakeValid`) execute sequentially inside advisory-locked '
        'transactions, production hosting favors strong per-core database clock speed and generous GiST index buffer memory rather '
        'than sprawling microservice counts (Table 7.1).'
    )
    add_styled_table(
        doc,
        tbl_id='Table 7.1',
        title='Server Compute and Spatial Database Sizing Matrix (Dev vs. Production)',
        headers=['Infrastructure Tier', 'Local Dev / Lab Environment', 'Recommended Production Deployment'],
        rows=[
            ['**Compute CPU**', '4+ Core x86_64 Workstation', '8–16 Core AMD EPYC / Intel Xeon (low single-core lock latency)'],
            ['**System RAM**', '8–16 GB Host Memory', '32–64 GB ECC RAM (dedicated PostGIS shared buffers & GiST cache)'],
            ['**Spatial Store**', 'Hermetic Go Memory or Docker PostGIS 16', 'Managed PostgreSQL 16 + PostGIS 3.4 (Pool `:5432`, `MaxConns: 20`)'],
            ['**API Runtime**', '`go run ./cmd/server` (`ENV=development`)', 'Multi-stage Alpine/Scratch container (`backend/Dockerfile`)'],
        ],
        col_ratios=[0.22, 0.34, 0.44],
        font_size=9.5
    )

    add_h2(doc, '7.2 Workstation, Mobile and GPU Compatibility Matrix')
    add_styled_table(
        doc,
        tbl_id='Table 7.2',
        title='Supported Client Mobile, Desktop Development and ML Training Targets',
        headers=['Deployment Target', 'Minimum Requirement', 'Verified Project Setup'],
        rows=[
            ['**Android Mobile Client**', 'Android 13+ (API 33+) recommended; targets API 36', 'Samsung `SM G990B2` (Android 16) + `emulator-5554` (Android 17, API 37).'],
            ['**ML Training Workstation**', 'Python 3.10+, CPU/CUDA GPU', 'ASUS TUF A16, NVIDIA GeForce RTX 5070 Laptop GPU (8 GB), PyTorch 2.11+cu128.'],
            ['**Continuous Integration**', 'GitHub Actions `ubuntu-latest`', 'Pinned Flutter `3.47.3` + Go toolchain + PostGIS integration test service.'],
        ],
        col_ratios=[0.24, 0.32, 0.44],
        font_size=9.5
    )

    add_h2(doc, '7.3 Canonical Package Manifest and SHA-256 Asset Registry')
    add_body(
        doc,
        'Both on-device pure-Dart model loaders (`CalorieModelEngine` and `TacticalAiEngine`) as well as Go’s `ml_ensemble.go` '
        'hash loaded JSON bundles on startup so truncated or modified model assets get flagged before execution (Table 7.3).'
    )
    add_styled_table(
        doc,
        tbl_id='Table 7.3',
        title='Canonical Runtime Dependencies and Verified ML Asset Integrity Registry',
        headers=['Artifact / Manifest File', 'Format / Footprint', 'Verified Integrity Check / Purpose'],
        rows=[
            ['`assets/models/calorie_trees.json`', 'LightGBM Quantile Trees (`605.5 KB`)', 'SHA-256: `d00dfa749a3b306c6ff22a738573782b012b723f2006e4b0014a90360615da84`'],
            ['`assets/models/tactical_guardian_weights.json`', 'PyTorch Weight Map (`1.51 MB`)', 'SHA-256: `02a828d01a5a312c974b93765ce46eb5361df8e7344976796013ed8a334d3ff2`'],
            ['`pubspec.yaml`', 'Dart SDK `^3.13.2` Manifest', 'Bundles `clipper2`, `flutter_map`, `hive`, `geolocator`, `provider`, `wakelock_plus`.'],
            ['`backend/go.mod`', 'Go `1.26.0` Module Spec', 'Requires `chi/v5`, `pgx/v5`, `golang-migrate/v4`, `gorilla/websocket`, `x/sync`.'],
        ],
        col_ratios=[0.30, 0.25, 0.45],
        font_size=9.3
    )

    add_h2(doc, '7.4 Container Topology and Local Operational Runbook')
    add_body(
        doc,
        'Starting the backend takes either the full containerized PostgreSQL/PostGIS stack (`docker-compose.yml`) or the lightweight '
        'zero-Docker Go server (`backend/cmd/server`) paired with Android ADB reverse tunneling (Listing 7.1, Table 7.4).'
    )
    add_code_block(
        doc,
        '# Workflow A: Full PostgreSQL 16 + PostGIS 3.4 Container Stack\n'
        'docker compose up -d\n'
        'curl http://localhost:8080/healthz\n\n'
        '# Workflow B: Hermetic In-Memory Go Dev Server (Windows PowerShell)\n'
        'cd backend; $env:ENV="development"; $env:AUTH_MODE="dev"; go run ./cmd/server\n\n'
        '# Workflow C: Connect Android Emulator to Local Go Server (:8081)\n'
        'adb reverse tcp:8081 tcp:8081\n'
        'flutter run --dart-define=API_BASE_URL=http://localhost:8081',
        caption='Listing 7.1: Reproducible Startup Commands for Docker PostGIS, Hermetic Go Dev and Android Emulator'
    )
    add_styled_table(
        doc,
        tbl_id='Table 7.4',
        title='Verified Backend and Client Configuration Flags (config.go and constants.dart)',
        headers=['Environment / Compile Flag', 'Default Value', 'Validation Rule / Runtime Impact'],
        rows=[
            ['`ENV` & `AUTH_MODE`', '`production` / `firebase`', '`AUTH_MODE=dev` strictly rejected unless `ENV=development`.'],
            ['`FIREBASE_PROJECT_ID`', 'Empty in dev (Required in prod)', 'Mandatory whenever `AUTH_MODE` is not `dev` (`ErrMissingFirebaseProjectID`).'],
            ['`MAX_POINTS_PER_RUN`', '`20000` points', 'Bounds JSON array parsing; paired with `2 MB` payload limit.'],
            ['`MAX_RUN_DURATION_SECONDS`', '`86400` (`24h`)', 'Rejects absurd multi-day workout duration uploads.'],
            ['`ENABLE_CADENCE_MODEL`', '`false`', 'Keeps Tier 2 ML cadence anti-cheat off until real IMU logs arrive.'],
            ['`ALLOW_TILE_PREFETCH` & `minTileCacheDays`', '`false` / `7` days', 'Honors OpenStreetMap Tile Usage Policy inside mobile client.'],
        ],
        col_ratios=[0.30, 0.22, 0.48],
        font_size=9.2
    )

    add_h2(doc, '7.5 Health Diagnostics and Observability Endpoints')
    add_body(
        doc,
        'Orchestrators monitor `/healthz` for process liveness separately from `/readyz` (which pings the database pool) so a brief '
        'DB failover never restarts healthy HTTP containers unnecessarily. HTTP counts, rejection reasons, and WebSocket socket totals '
        'publish to `/metrics`, guarded optionally by Bearer `METRICS_TOKEN` authentication.'
    )

    add_h2(doc, '7.6 Three-Tier Offline Circuit Breaker and Recovery Summary')
    add_body(doc, 'Even when cellular coverage disappears completely, client storage protects workout logs across three fallbacks:')
    add_numbered_item(doc, 1, '**On-Device Execution (Layer 1):** `Clipper2`, ZUPT/Kalman, `SavedLoopService`, `ExplorationService`, `CalorieModelEngine`, and `TacticalAiEngine` compute results locally with zero server calls.')
    add_numbered_item(doc, 2, '**Encrypted Persistent Sync (Layer 2):** Non-simulated finished runs enqueue into AES-256 `unsynced_runs_v2` and retry on exponential backoff (`2s -> 60s`, ±25% jitter).')
    add_numbered_item(doc, 3, '**Quarantine & Permanent Rejection Isolation (Layer 3):** Unreadable Hive boxes move cleanly to timestamped quarantine via `BoxQuarantineService`, while permanent `4xx` API errors halt retries into `rejected_runs_v1`.')

    # =========================================================================
    # CHAPTER 8: GOVERNANCE, PRIVACY-BY-DESIGN AND SOCIO-ECONOMIC IMPACT
    # =========================================================================
    add_h1(doc, 'CHAPTER 8: GOVERNANCE, PRIVACY-BY-DESIGN AND SOCIO-ECONOMIC IMPACT', page_break_before=True)

    add_h2(doc, '8.1 Local Biometrics Isolation (Aligned with DPDP and GDPR Principles)')
    add_body(
        doc,
        'We engineered Territory Runner around strict data minimization aligned with India’s Digital Personal Data Protection (DPDP) '
        'Act and European GDPR principles—while noting clearly that no formal external legal compliance audit has been performed at '
        'this Minor Project-I stage. Optional athlete weight, height, age, biological sex, calorie ranges, step counts, avatar loadouts, '
        'and visited exploration tiles stay locally inside `SharedPreferences` and Hive boxes. Checking `submitRun` in '
        '`lib/services/api_client.dart` confirms none of those health attributes ship in `POST /v1/runs`. Friend feed sharing '
        '(`share_runs_with_friends`) defaults to `false`, and calling `DELETE /v1/me` cascades erasure across database tables.'
    )

    add_h2(doc, '8.2 Dual-Layer Privacy Zones and Social Moderation Safeguards')
    add_body(
        doc,
        'Because almost every runner starts right outside a dorm, house, or workplace, `PrivacyZoneService` (`lib/services/privacy_zone_service.dart`) '
        'lets players draw up to **`5` circular exclusion zones** sized between **`50 m` and `2,000 m`**. Coordinates landing inside an '
        'active circle drop silently before local GPX/card exports and before recording tiles in `ExplorationService`. On the backend, '
        '`MaskPath` (`backend/internal/geo/privacy.go`) scrubs friend-feed polylines and `ws/hub.go` suppresses live WebSocket presence '
        'updates whenever an athlete moves within their protected circle.'
    )
    add_body(
        doc,
        'Social features enforce mutual approval through non-sequential `RUN-XXXXXX` friend tags, one-tap blocking that cancels '
        'active friendships and duels instantaneously, Unicode NFKC team-name cleanup (`3 changes / 24h` cap), and abuse report categories.'
    )

    add_h2(doc, '8.3 Explicit Simulation Isolation and Fair Competition')
    add_body(
        doc,
        'Indoor Demo Mode and the Virtual Pacer allow classroom evaluation without spoiling public leaderboards. Any simulated session '
        'carries `isSimulated = true`, shows a prominent `SIMULATED (DEMO)` badge on the HUD, gets filtered out by `SyncQueueService.enqueueRun` '
        'before hitting encrypted queues, stays labeled `"Demo run"` inside local history, and gets blocked with `HTTP 400 SIMULATED_RUN_REJECTED` '
        'if a modified binary ever sends `simulated: true` to `POST /v1/runs`.'
    )

    add_h2(doc, '8.4 Community Fitness, Duels, Crews and Weekly Leagues')
    add_body(
        doc,
        'Healthy friendly competition pairs clear rules with zero-guilt team goals: 24-hour duels lock both challengers inside the same '
        '`activity_type` (`running`, `walking`, or `cycling`) with `0–1000 XP` stakes; collaborative Crews gather up to 10 teammates '
        'toward shared territory and distance milestones; weekly leagues reset every Monday `00:00 UTC` across Bronze, Silver, Gold, '
        'and Diamond cohorts; and opt-in feeds stick to constructive reactions (`kudos`, `clap`, `fire`, `strong`).'
    )

    add_h2(doc, '8.5 STRIDE Security Threat Model and Control Matrix (Table 8.1)')
    add_styled_table(
        doc,
        tbl_id='Table 8.1',
        title='STRIDE Threat Model Categories Mapped to Implemented Defense Controls',
        headers=['STRIDE Category', 'Target Attack Surface', 'Implemented Architectural Safeguard'],
        rows=[
            ['**Spoofing**', 'Auth Tokens & Mock GPS Locations', 'Firebase RS256 public-key verification, `is_mocked` flag checks, and velocity recalculation (`detector.go`).'],
            ['**Tampering**', 'Polygon Claims & ML Assets', 'Authoritative PostGIS mutations inside `pg_advisory_xact_lock`, Hive AES-256, and SHA-256 ML hashes.'],
            ['**Repudiation**', 'Duplicate Run / Corruption Disputes', 'Unique `(user_id, idempotency_key)` constraint + `BoxQuarantineService` non-destructive event logs.'],
            ['**Information Disclosure**', 'Home Origin & Backups', 'Dual-layer `50–2000 m` privacy zones (max 5), `allowBackup="false"`, and server Gemini key isolation.'],
            ['**Denial of Service**', 'API Floods & Spatial Deadlocks', 'Per-user Chi rate limiters, `2 MB` body cap, `pg_advisory_xact_lock`, 5s FCM timeout, and `singleflight`.'],
            ['**Elevation of Privilege**', 'Duels, Factions & Demo Abuse', '`chk_duels_no_self`, `uq_duels_active_pair`, NFKC faction filter (`3/day`), and `SIMULATED_RUN_REJECTED`.'],
        ],
        col_ratios=[0.18, 0.25, 0.57],
        font_size=9.5
    )

    add_h2(doc, '8.6 Phased Rollout and Future Ecosystem Roadmap')
    add_bullet(doc, '**Phase 1 (Campus Beta):** Host a single-node Go + PostGIS deployment with Demo Mode enabled so PIET students can test onboarding loops safely.')
    add_bullet(doc, '**Phase 2 (Field Accelerometer Calibration):** Collect opt-in synchronized GPS + IMU logs (`ml/data/import_app_traces.py`) from >= 30 runners before enabling Tier 2 ML cadence checks.')
    add_bullet(doc, '**Phase 3 (Wearables & City Parks):** Wire Health Connect / HealthKit watch calorie scaling (`_watchCalorieFactor`) alongside municipal park seasonal challenges.')

    # =========================================================================
    # CHAPTER 9: CONCLUSION, FUTURE SCOPE AND REFERENCES
    # =========================================================================
    add_h1(doc, 'CHAPTER 9: CONCLUSION, FUTURE SCOPE AND REFERENCES', page_break_before=True)

    add_h2(doc, '9.1 Core Engineering Outcomes and Architectural Trade-Offs')
    add_body(
        doc,
        'Over this Minor Project-I semester, Territory Runner brought together everyday GPS fitness tracking and persistent '
        'neighborhood strategy without trading away database fairness or mobile smoothness. Four main outcomes summarize what we built:'
    )
    add_bullet(doc, '**Verifiable Spatial Fairness:** Combining `pg_advisory_xact_lock`, shielded rival subtraction (`ST_Difference`) before `ST_Union`, `net_new + stolen` rewards, and area-weighted strength blocks duplicate-run XP farming and double ownership cleanly.')
    add_bullet(doc, '**Crash-Safe Offline Storage:** AES-256 encrypted Hive queues, `BoxQuarantineService` non-destructive backup recovery, ZUPT standstill gating, and `2s -> 60s` exponential backoff preserve workouts across cellular dropouts.')
    add_bullet(doc, '**Smooth Calm UI:** Stripping per-frame blur layers over scrolling OpenStreetMap views, smoothing `AppIntroGate` to `2200 ms`, checking `48dp` targets, and passing `2.0x` text scaling keep outdoor readability sharp.')
    add_bullet(doc, '**Measured, Honest ML Choices:** Running pure-Dart LightGBM quantiles (`0.764 kcal/min` MAE) and RTX 5070-trained `TacticalGuardianNet` (`72,710` params) locally while consciously leaving server ML anti-cheat bans off avoids unfair false flags.')

    add_h2(doc, '9.2 Honest Project Limitations and Future Scope')
    add_body(
        doc,
        'Being honest about remaining boundaries sets clear priorities for our next project stage:'
    )
    add_numbered_item(doc, 1, '**Zero Real Field Accelerometer Logs (`ml/data/app_traces/`):** Because public GeoLife data lacks IMU readings and zero phone traces are recorded yet, `ENABLE_CADENCE_MODEL` stays `false` until at least 30 multi-user smartphone logs arrive.')
    add_numbered_item(doc, 2, '**Synthetic Physiology & Heuristic ML Datasets:** Both the calorie surrogate (`120,000` samples) and `TacticalGuardianNet` (`100,000` samples) trained on synthetic telemetry generated from physical equations rather than laboratory VO2 cart tests or long-term longitudinal logs.')
    add_numbered_item(doc, 3, '**Windows Local Docker PostGIS Constraint:** Local tests exercised all `804` Flutter cases and `11` Go backend packages via the hermetic memory store because Docker Desktop was inactive locally; full PostGIS container integration runs inside CI workflows.')
    add_numbered_item(doc, 4, '**Outdoor 120 Hz Frame Telemetry:** Future outdoor sprints across varied mid-range Android handsets will record hardware DevTools frame histograms (`p95`/`p99`) beyond emulator profiling.')

    add_h2(doc, '9.3 Annotated Technical References')
    refs = [
        '[1] American College of Sports Medicine (ACSM), *ACSM\'s Guidelines for Exercise Testing and Prescription*, 11th ed., Wolters Kluwer, 2021.',
        '[2] A. E. Minetti, C. Moia, G. S. Roi, D. Susta, and G. Ferretti, "Energy cost of walking and running at extreme uphill and downhill slopes," *Journal of Applied Physiology*, vol. 93, no. 3, pp. 1039–1046, 2002.',
        '[3] M. D. Mifflin, S. T. St Jeor, L. A. Hill, B. J. Scott, S. A. Daugherty, and Y. O. Koh, "A new predictive equation for resting energy expenditure in healthy individuals," *American Journal of Clinical Nutrition*, vol. 51, no. 2, pp. 241–247, 1990.',
        '[4] J. C. Martin, D. L. Milliken, J. E. Cobb, K. L. McFadden, and A. R. Coggan, "Validation of a mathematical model for road cycling power," *Journal of Applied Biomechanics*, vol. 14, no. 3, pp. 276–291, 1998.',
        '[5] D. H. Douglas and T. K. Peucker, "Algorithms for the reduction of points required to represent a digitized line or its caricature," *Cartographica*, vol. 10, no. 2, pp. 112–122, 1973.',
        '[6] PostGIS Project Steering Committee, *PostGIS 3.4 Spatial and Geographic Objects for PostgreSQL Manual (EPSG:4326 Geography & GiST)*, OSGeo, 2024.',
        '[7] A. Johnson, *Clipper2: Polygon Clipping, Offsetting and Boolean Operations Library*, Open-Source Documentation, 2023.',
        '[8] OpenStreetMap Foundation, *OpenStreetMap Tile Usage Policy and Raster Cartography Guidelines*, OSM Wiki, 2025.',
        '[9] Y. Zheng, L. Zhang, X. Xie, and W.-Y. Ma, "GeoLife GPS Trajectories Dataset Version 1.3," Microsoft Research Asia, 2012.',
        '[10] Go Authors and Chi Contributors, *Go Language Runtime & Chi v5 Lightweight Idiomatic HTTP Router Documentation*, 2025.',
        '[11] Google Flutter & Dart Teams, *Flutter 3.47 UI Toolkit, Provider State Management & Impeller Rendering Engine Documentation*, Google LLC, 2026.',
        '[12] G. Ke et al., "LightGBM: A Highly Efficient Gradient Boosting Decision Tree," *Advances in Neural Information Processing Systems (NeurIPS)*, 2017.',
        '[13] A. Paszke et al., "PyTorch: An Imperative Style, High-Performance Deep Learning Library," *NeurIPS*, 2019.',
        '[14] Y. Romano, E. Patterson, and E. Candes, "Conformalized Quantile Regression," *NeurIPS*, 2019.',
        '[15] PostgreSQL Global Development Group, *PostgreSQL 16 Explicit Locking and Advisory Locks Documentation*, 2024.',
    ]
    for ref in refs:
        add_body(doc, ref, space_after=4)
