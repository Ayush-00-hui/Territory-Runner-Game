<div align="center">

<img src="assets/logo.png" width="110" alt="Territory Runner Crest" />

# A Project Report on
## (Minor Project-I)
# Territory Runner: Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform

*Submitted in partial fulfillment of the requirements for the award of the degree of*  
**Bachelor of Technology in Computer Science & Engineering (Artificial Intelligence and Machine Learning)**

### Submitted By
**Ayush** (Roll No: `________`) — *Backend, PostGIS Spatial Engine & Anti-Cheat Lead*  
**Gurudutt** (Roll No: `________`) — *Flutter Mobile Client, Calm Design System & Offline Sync Lead*  
**Avinash** (Roll No: `________`) — *Computational Geometry, WebSockets & AI/ML Lead*

### Under the Supervision of
**`[Supervisor Name]`**  
*(Assistant Professor, Department of CSE (AI&ML))*

**Panipat Institute of Engineering & Technology, Samalkha, Panipat**  
**Kurukshetra University Kurukshetra, India**  
*(2024–2028)*

</div>

---

## CANDIDATE DECLARATION

We hereby confirm that the Minor Project-I software build and accompanying manuscript titled **“Territory Runner: Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform”** represent independent engineering work completed by our team at Panipat Institute of Engineering and Technology (PIET), Samalkha. Every Flutter mobile module, Go spatial microservice, PostgreSQL/PostGIS migration, computational geometry engine, and machine learning pipeline recorded across these pages took shape under the mentorship of our project supervisor in the Department of CSE (AI&ML).

We also verify that this manuscript has never been lodged at Kurukshetra University or any outside academic institution toward an alternate diploma or degree.

| Candidate Details | Signature & Date |
| :--- | :--- |
| **Ayush** (Roll No: `________`)<br>B.Tech CSE (AI&ML), PIET, Samalkha, Panipat | Signature: ___________________<br>Date: 02 December 2026 |
| **Gurudutt** (Roll No: `________`)<br>B.Tech CSE (AI&ML), PIET, Samalkha, Panipat | Signature: ___________________<br>Date: 02 December 2026 |
| **Avinash** (Roll No: `________`)<br>B.Tech CSE (AI&ML), PIET, Samalkha, Panipat | Signature: ___________________<br>Date: 02 December 2026 |

---

## CERTIFICATE OF APPROVAL

Certified that **Ayush**, **Gurudutt**, and **Avinash** completed the Minor Project-I implementation and documentation entitled **“Territory Runner: Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform”** during the 2026–2027 academic term within the Department of CSE (AI&ML), Panipat Institute of Engineering and Technology, Samalkha, affiliated with Kurukshetra University Kurukshetra.

During periodic reviews, the group built a full-stack, offline-first spatial fitness platform combining a Flutter mobile client, a server-authoritative Go + PostgreSQL/PostGIS backend, deterministic kinematic anti-cheat gates, dual-layer privacy masking, and on-device quantile machine learning models.

| Approving Authority | Signature & Date |
| :--- | :--- |
| **`[Supervisor Name]`**<br>Project Supervisor & Assistant Professor, Department of CSE (AI&ML)<br>PIET, Samalkha, Panipat | Signature: ___________________<br>Date: ________________________ |
| **`[HOD Name]`**<br>Head of Department, Department of CSE (AI&ML)<br>PIET, Samalkha, Panipat | Signature: ___________________<br>Date: ________________________ |
| **External Examiner**<br>Appointed by Kurukshetra University<br>Kurukshetra, Haryana, India | Signature: ___________________<br>Date: ________________________ |

---

## ACKNOWLEDGEMENT

We thank our project supervisor in the Department of CSE (AI&ML), PIET Samalkha, for steady technical feedback throughout backend concurrency debugging, PostGIS geometry parity verification, machine learning honesty audits, and iterative interface design reviews.

We also thank the Head of the Department of CSE (AI&ML) for fostering practical systems engineering inside the department and enabling compute access for GPU neural training, Android emulator testing, and verification experiments.

Open-source maintainers behind Flutter, Go, Chi, PostgreSQL, PostGIS, Clipper2, LightGBM, PyTorch, and OpenStreetMap deserve credit for publishing reliable libraries and documentation without which full-stack spatial prototyping would remain out of reach for student teams.

Lastly, we appreciate our families and classmates in CSE (AI&ML) for real-world walk and run feedback across loop-closure flows, outdoor readability checks, and usability testing.

---

## EXECUTIVE ABSTRACT

Standard fitness trackers record passive one-dimensional breadcrumbs—distance, pace, and elapsed time—without giving runners any lasting stake in the neighborhoods they cover. Conversely, early location-based games force movement onto rigid hexagonal grids or fixed map portals, turning outdoor exercise into stop-and-go screen tapping.

To bridge athletic endurance with genuine spatial strategy, our CSE (AI&ML) team engineered **Territory Runner**—a full-stack, offline-first platform pairing a Flutter mobile client with a server-authoritative Go and PostgreSQL/PostGIS backend. As an athlete runs, walks, or cycles along city streets or parks, self-intersecting paths and proximity-snapped loops enclose arbitrary organic 2D polygons in real time. On the phone, Clipper2 renders instant optimistic territory previews while encrypted Hive storage (AES-256 with hardware-backed keys and safe quarantine recovery) protects active runs against process death or cellular dropouts.

When synced, the Go backend acquires a transaction-scoped PostgreSQL advisory lock (`pg_advisory_xact_lock`), checks physical kinematics (speed ceilings, teleport jumps, acceleration bounds, and motion cadence sanity), clips overlapping shielded rival land (`ST_Difference`), unions net-new ground (`ST_Union`), and computes geodesic area (`ST_Area(geom::geography)`), awarding XP strictly on net-new plus stolen square meters. Dual-layer privacy zones redact sensitive coordinates on-device and suppress live WebSocket radar broadcasts. On-device quantile ML models (`LightGBM` calorie surrogate and `PyTorch` Tactical Guardian net trained on an NVIDIA RTX 5070 Laptop GPU) provide honest `[P10, P50, P90]` calorie ranges and adaptive pacing without ever uploading body metrics. Automated verification confirms **804/804 Flutter tests passing**, **11/11 Go packages passing**, **0 analyzer warnings**, and a **72.6 MB release APK** compiled cleanly.

- **Keywords:** Volumetric & 2D Spatial Sovereignty, PostGIS `pg_advisory_xact_lock`, Clipper2 Parity, Kinematic Anti-Cheat, Offline-First Hive AES-256, LightGBM Quantile Regression, Calm Moss Design System, ISO/OGC Geodesy.

---

## TABLE OF CONTENTS

| Section | Page / Scope |
| :--- | :--- |
| Candidate Declaration | Front Matter |
| Certificate of Approval | Front Matter |
| Acknowledgement | Front Matter |
| Executive Abstract | Front Matter |
| List of Tables | Front Matter |
| List of Figures | Front Matter |
| Nomenclature and Abbreviations | Front Matter |
| **CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION** | **1** |
| 1.1 Passive 1D Fitness Trackers vs. Spatial Sovereignty | 1 |
| 1.2 Failure Modes of Grid-Locked Games & Client-Trusted Trackers | 1 |
| 1.3 Privacy Leakage, GPS Jitter, and Subsurface/Signal Dropouts | 2 |
| 1.4 Project Motivation: Organic Real-World Running Loops | 2 |
| 1.5 Key Engineering Investigation Questions | 2 |
| 1.6 Structure of the Document | 3 |
| 1.7 Case Illustration: Duplicate Re-Run vs. Net-New Sovereignty | 3 |
| **CHAPTER 2: DOMAIN SURVEY AND GLOBAL BENCHMARKS** | **4** |
| 2.1 Evolution of Mobile Activity Tracking & Location Games | 4 |
| 2.2 Comparative Review of Fitness & Geo-Strategy Platforms | 4 |
| 2.3 Server-Authoritative Spatial Concurrency Models | 4 |
| 2.4 On-Device Physiological & Kinematic Modeling Approaches | 5 |
| 2.5 Cross-Platform Capability Matrix (Table 2.1) | 5 |
| 2.6 Unresolved Operational Gaps in Outdoor Running Apps | 5 |
| 2.7 Spatial Geometry & Storage Trade-offs (Table 2.2) | 6 |
| **CHAPTER 3: SYSTEM OBJECTIVES, REQUIREMENTS & FEASIBILITY** | **7** |
| 3.1 Primary Architectural Targets | 7 |
| 3.2 Functional Capability Matrix (FR-1 to FR-10) | 7 |
| 3.3 Non-Functional Benchmarks & Fault-Tolerance SLAs | 8 |
| 3.4 Regulatory Context, Privacy & Store Compliance | 8 |
| 3.5 Engineering Feasibility & Risk Mitigation Register | 9 |
| 3.6 Stakeholder Workflows & Role-Based Capabilities (Table 3.4) | 9 |
| **CHAPTER 4: MULTI-TIER ARCHITECTURE & TECHNOLOGY STACK** | **10** |
| 4.1 Decoupled Four-Tier Application Topology (Figure 4.1) | 10 |
| 4.2 Verified Production Technology Stack (Table 4.1) | 10 |
| 4.3 End-to-End Run Conquest & Sync Sequence (Figure 4.2) | 11 |
| 4.4 Spatial Database Schema & 18 PostGIS Migrations (Table 4.2) | 12 |
| 4.5 RESTful & WebSocket Endpoint Contracts (Table 4.3) | 12 |
| 4.6 Network Resilience, Exponential Backoff & Offline Failover | 13 |
| 4.7 Encrypted Hive Storage & Safe Box Quarantine (`T6`) | 13 |
| 4.8 Real-Time WebSocket Hub with Singleflight Coalescing | 14 |
| 4.9 Entity-Relationship Cardinality & Cascade Lifecycle (Figure 4.3) | 14 |
| **CHAPTER 5: COMPUTATIONAL GEOMETRY, BIOMECHANICS & AI/ML** | **15** |
| 5.1 Geodesic Shoelace Area vs. PostGIS Geography Parity | 15 |
| 5.2 Dynamic GPS-Scaled Loop Closure & Lasso Snapping | 15 |
| 5.3 Net-New Area Accounting, Shield Clipping & Weighted Decay | 16 |
| 5.4 Signal Hygiene: ZUPT, 2D Kalman Filter & Auto-Pause Hysteresis | 17 |
| 5.5 Phase 4 High-Value Features (F1–F6) | 17 |
| 5.6 Conditional ML Philosophy & GPU Hardware Verification | 18 |
| 5.7 Calorie Surrogate Quantile Regressor & Tactical Guardian Net | 18 |
| 5.8 Why Black-Box Anti-Cheat ML Was Rejected in Production | 19 |
| 5.9 Geometry Hygiene, Collinear Overlap & Thinness Guards | 19 |
| **CHAPTER 6: VISUALIZATION, CASE STUDIES & BENCHMARKS** | **20** |
| 6.1 Evaluation Environment & Client Hardware Matrix | 20 |
| 6.2 Calm Moss & Neutral Obsidian Design System (Figures 6.1–6.4) | 20 |
| 6.3 Performance Smoothness Engineering (Phase 2 & UI Polish) | 21 |
| 6.4 Multi-Site & Golden Fixture Parity Case Studies | 21 |
| 6.5 Measured Test Suites, Static Analysis & Release Build (Table 6.1) | 22 |
| 6.6 ML Evaluation & Anti-Cheat GeoLife Benchmarks (Table 6.2) | 22 |
| 6.7 Economy & Balance 4-Week Simulation Results (Table 6.3) | 23 |
| 6.8 End-to-End Athlete Workflow Verification on Android Emulator | 23 |
| 6.9 Accessibility, 2.0x Text Scaling & Reduced Motion | 23 |
| **CHAPTER 7: DEPLOYMENT INFRASTRUCTURE & SPECIFICATIONS** | **24** |
| 7.1 Server Compute & Spatial Database Sizing (Table 7.1) | 24 |
| 7.2 Workstation, Mobile & GPU Compatibility Matrix (Table 7.2) | 24 |
| 7.3 Canonical Package Manifest & Runtime Environment (Table 7.3) | 25 |
| 7.4 Container Topology & Local Operational Runbook | 25 |
| 7.5 Health Diagnostics (`/healthz`, `/readyz`, `/metrics`) | 26 |
| 7.6 Three-Tier Offline Circuit Breaker & Sync Queue Flow | 26 |
| **CHAPTER 8: GOVERNANCE, PRIVACY & SOCIO-ECONOMIC IMPACT** | **27** |
| 8.1 Zero-Knowledge On-Device Biometrics (India DPDP & GDPR) | 27 |
| 8.2 Dual-Layer Privacy Zones & Social Moderation Safeguards | 27 |
| 8.3 Explicit Simulation Isolation & Fair Play Integrity | 27 |
| 8.4 Community Fitness, Duels, Crews & Weekly Leagues | 28 |
| 8.5 Security, Auditability & Compliance Controls (Table 8.1) | 28 |
| 8.6 Phased Deployment & Future Ecosystem Extensions | 28 |
| **CHAPTER 9: CONCLUSION, REFERENCES & APPENDICES** | **29** |
| 9.1 Core Engineering Outcomes & Architectural Trade-offs | 29 |
| 9.2 System Limitations & Future Investigation Pathways | 29 |
| 9.3 Annotated Technical References | 30 |
| **APPENDIX A: MATHEMATICAL SYMBOL LEDGER** | **31** |
| **APPENDIX B: REAL-WORLD API & WEBSOCKET PAYLOAD SPEC** | **31** |
| **APPENDIX C: REGRESSION, PARITY & SECURITY TEST MATRIX** | **32** |
| **APPENDIX D: SOURCE REPOSITORY MODULE DIRECTORY** | **32** |
| **APPENDIX E: VIVA-VOCE ARCHITECTURAL DESIGN Q&A** | **33** |

---

## LIST OF TABLES

| Table | Title |
| :--- | :--- |
| Table 2.1 | Global Fitness & Location-Game Platforms vs. Territory Runner Comparison |
| Table 2.2 | Spatial Geometry & Storage Representation Trade-offs |
| Table 3.1 | Functional Requirements Specification (FR-1 through FR-10) |
| Table 3.2 | Non-Functional Quality & SLA Benchmarks (NFR-1 through NFR-8) |
| Table 3.3 | Technical Risk Register & Architectural Mitigation Matrix |
| Table 3.4 | Stakeholder Personas, Interactions & Certified System Outputs |
| Table 4.1 | Verified Production Technology Stack Across All 4 Tiers |
| Table 4.2 | PostgreSQL + PostGIS Spatial Schema Specification (`backend/migrations/`) |
| Table 4.3 | Authoritative FastAPI/Chi REST & WebSocket Endpoint Contracts |
| Table 5.1 | Tri-Modality Athletic Thresholds & Speed Ceilings |
| Table 5.2 | Phase 4 High-Value Feature Mechanics (F1–F6) |
| Table 5.3 | Conditional ML Decision Matrix (Adopted vs. Rejected Domains) |
| Table 6.1 | Observed Build, Automated Test & Static Analysis Verification Summary |
| Table 6.2 | GPS-Only Anti-Cheat LOUO-CV Benchmarks (311,383 GeoLife Windows) |
| Table 6.3 | 4-Week Economy & Balance Simulation Summary Across Athlete Archetypes |
| Table 7.1 | Server Compute & Spatial Database Sizing Matrix |
| Table 7.2 | Client Mobile, Desktop & GPU Compatibility Matrix |
| Table 7.3 | Canonical Runtime Dependencies & Asset Integrity Registry |
| Table 8.1 | STRIDE Security, Privacy & Regulatory Compliance Control Matrix |
| Table A.1 | Formal Mathematical Notation & Spatial Domain Definitions |
| Table C.1 | End-to-End Integration, Parity & Quarantine Test Matrix |
| Table D.1 | Core Source Code Modules Across Flutter, Go Backend & Python ML |
| Table E.1 | Key Architectural Design Trade-Offs & Viva-Voce Justifications |

---

## LIST OF FIGURES

| Figure | Title |
| :--- | :--- |
| Figure 4.1 | Decoupled 4-Tier Territory Runner System Architecture & Data Flow |
| Figure 4.2 | End-to-End Run Conquest, Advisory Lock & Async Push Lifecycle |
| Figure 4.3 | PostgreSQL/PostGIS Entity-Relationship Schema & Cascade Ownership |
| Figure 6.1 | Athlete Home Dashboard & Daily Quests (`docs/assets/home_screen.png`) |
| Figure 6.2 | OpenStreetMap Cartography & Territory Defense (`docs/assets/map_screen.png`) |
| Figure 6.3 | Live Athletic Telemetry HUD & Closure Bar (`docs/assets/live_run.png`) |
| Figure 6.4 | Tools Sheet & Training Calibration (`docs/assets/tools_sheet.png`) |
| Figure 6.5 | GPS-Only Anti-Cheat Precision-Recall Curves (`ml/reports/figures/pr_curves.png`) |
| Figure 6.6 | Calibration Reliability Curves (`ml/reports/figures/calibration_curves.png`) |

---

## NOMENCLATURE AND ABBREVIATIONS

| Abbreviation | Full Term |
| :--- | :--- |
| **ACSM** | American College of Sports Medicine |
| **AES-GCM** | Advanced Encryption Standard — Galois/Counter Mode |
| **AMOLED** | Active-Matrix Organic Light-Emitting Diode |
| **ASGI / HTTP** | Web & RESTful Transport Layers |
| **DPDP** | Digital Personal Data Protection Act (India) |
| **ECE** | Expected Calibration Error |
| **FCM** | Firebase Cloud Messaging (HTTP v1 API) |
| **FPR** | False Positive Rate |
| **GDPR** | General Data Protection Regulation |
| **GiST** | Generalized Search Tree Spatial Index (PostGIS) |
| **GNSS / GPS** | Global Navigation Satellite System / Global Positioning System |
| **HUD** | Heads-Up Display |
| **JWT** | JSON Web Token (RS256 Asymmetric Signature) |
| **LOUO-CV** | Leave-One-User-Out Cross-Validation |
| **MAE / MAPE** | Mean Absolute Error / Mean Absolute Percentage Error |
| **OCC** | Optimistic Concurrency Control |
| **OSRM** | Open Source Routing Machine |
| **OSM** | OpenStreetMap |
| **PostGIS** | Spatial Database Extension for PostgreSQL 16 |
| **RDP** | Ramer-Douglas-Peucker Path Decimation Algorithm |
| **SPM** | Steps Per Minute (Biomechanical Cadence) |
| **STRIDE** | Spoofing, Tampering, Repudiation, Info Disclosure, DoS, Elevation of Privilege |
| **ZUPT** | Zero-Velocity Update Stationary Drift Filter |

---

## CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION

### 1.1 Passive 1D Fitness Trackers vs. Spatial Sovereignty
Popular running applications such as Strava, Nike Run Club, and Apple Fitness record workouts as passive one-dimensional polylines. They compute distance, split pace, and elapsed moving time accurately, yet once an athlete finishes a run, the route sits in a chronological feed with zero spatial persistence or neighborhood interaction. Running the same 3 km park loop fifty times offers no territorial continuity, defense urgency, or geographic stakes.

On the other hand, first-generation location games such as Ingress, Pokémon GO, and Turf discretize the world into rigid hexagonal cells (Uber H3, Google S2) or pre-placed portals. Athletes end up stopping mid-stride at street corners to tap screens, breaking aerobic rhythm and reducing real-world geography to coarse tile grids.

### 1.2 Failure Modes of Grid-Locked Games & Client-Trusted Trackers
While scoping **Territory Runner** inside the Department of CSE (AI&ML) at PIET Samalkha, we audited how existing mobile GPS games break down in practice:
1. **Double-Credit & Re-Run Inflation:** Naive apps that credit raw `loop.AreaSqMeters` every time a runner circles their own block allow players to farm infinite XP and leaderboard points without exploring new ground.
2. **Double Ownership & Unclipped Shields:** If a runner overlaps a shielded rival's polygon and the server only skips mutating the rival without subtracting the shielded geometry from the attacker's loop, two players simultaneously "own" the same ground.
3. **Silent Local Data Loss:** Deleting corrupted local Hive boxes instead of quarantining them destroys hours of unsynced workout history when an Android KeyStore key mismatches after a restore.
4. **Screen-Lock GPS Dropouts:** Standard mobile apps get throttled by Android Doze or iOS background suspension within minutes of locking the screen.

### 1.3 Privacy Leakage, GPS Jitter, and Subsurface/Signal Dropouts
Outdoor runners start and finish runs at their front door. Publishing raw GPS polylines to friend feeds or live presence maps immediately exposes home and workplace addresses. Similarly, standing still at a traffic signal under tall buildings causes raw GNSS multi-path drift that can add hundreds of phantom meters to a workout unless filtered carefully.

### 1.4 Project Motivation: Organic Real-World Running Loops
Territory Runner was built to restore natural athletic flow:
- **Continuous Organic 2D Polygons:** Run, walk, or cycle freely. Crossing an earlier breadcrumb or closing within an accuracy-scaled proximity radius automatically snaps a closed polygon without touching the screen.
- **Server-Authoritative Truth:** The mobile phone is treated as an untrusted sensor client. Every polygon union, rival carve, shield check, and XP award is resolved atomically by Go and PostgreSQL 16 + PostGIS 3.4 inside transaction-scoped advisory locks.
- **Offline-First & Calm Design:** Runs survive dead cellular zones via encrypted Hive queues, while a calm single-accent ("Calm Moss" `#A3C586` on "Neutral Obsidian" `#0D0F11`) interface keeps outdoor legibility crisp with zero neon glare.

### 1.5 Key Engineering Investigation Questions
Building a production-grade spatial platform required answering four concrete engineering questions:
- **Q1 — Concurrent Spatial Safety:** How do we prevent race conditions and geometry corruption when two runners carve overlapping blocks simultaneously?
- **Q2 — Client vs. Server Geometry Parity:** How do we give the runner instant 60 FPS optimistic polygon feedback offline using Clipper2 while keeping final area within $< 0.5\%$ of PostGIS `ST_Area(geom::geography)`?
- **Q3 — Honest Anti-Cheat Without False Bans:** How do we block vehicular cheating (cars, trains, spoofing) without falsely flagging legitimate sprinters or cyclists in urban stop-and-go traffic?
- **Q4 — On-Device Privacy & Biometrics:** How do we compute accurate calorie burn ranges and urban exploration maps without ever uploading weight, height, age, or home coordinates?

### 1.6 Structure of the Document
- **Chapter 2** reviews existing fitness trackers, geo-games, concurrency models, and geometry representations.
- **Chapter 3** defines functional requirements (FR-1 to FR-10), SLAs, regulatory compliance, and risk mitigations.
- **Chapter 4** walks through our 4-tier Flutter + Go + PostGIS + Python ML architecture, schemas, and APIs.
- **Chapter 5** details our computational geometry, ZUPT filtering, net-new accounting, Phase 4 features, and ML decisions.
- **Chapter 6** presents live UI screenshots, emulator validation, 804 Flutter + 11 Go package benchmarks, and GeoLife/economy evaluations.
- **Chapter 7** provides hardware sizing, runtime manifests, and Docker/dev operational runbooks.
- **Chapter 8** covers DPDP/GDPR privacy guarantees, dual-layer privacy zones, and STRIDE security controls.
- **Chapter 9 & Appendices** summarize outcomes, limitations, references, equations, payloads, test matrices, and Viva Q&A.

### 1.7 Case Illustration: Duplicate Re-Run vs. Net-New Sovereignty
Suppose an athlete runs a $10,000\text{ m}^2$ loop around a neighborhood park on Monday, claiming $10,000\text{ m}^2$ and earning $500\text{ XP}$. If they run the exact same loop on Tuesday while their land is still intact, a naive raw-area system would award another $+10,000\text{ m}^2$ and $+500\text{ XP}$. Under Territory Runner's server-authoritative net accounting, `net_new = Area(new_geom) - Area(old_geom) = 0 m²`. The athlete still fortifies their territory's area-weighted strength and defense shield for 120 minutes, while leaderboard and league points reward genuinely new ground or rival territory conquest (`gained = net_new + stolen`).

---

## CHAPTER 2: DOMAIN SURVEY AND GLOBAL BENCHMARKS

### 2.1 Evolution of Mobile Activity Tracking & Location Games
First-generation GPS trackers digitized stopwatches and pedometers onto smartphone maps, focusing purely on personal analytics. Later social platforms added segment leaderboards (e.g., Strava Segments), which still treated space as one-dimensional lines along roads. Meanwhile, augmented-reality games introduced spatial competition over city landmarks, but relied on discrete cell grids (S2/H3) that decoupled territory boundaries from the actual path an athlete ran.

### 2.2 Comparative Review of Fitness & Geo-Strategy Platforms
Examining market leaders revealed two clear gaps: fitness apps lack persistent spatial ownership and live defense stakes, while location games lack real athletic kinematics (auto-pause hysteresis, ZUPT drift rejection, physiological calorie quantiles, structured training plans, and background screen-lock durability).

### 2.3 Server-Authoritative Spatial Concurrency Models
When multiple players modify overlapping geometries in PostgreSQL/PostGIS:
- **Optimistic Concurrency Control (OCC)** aborts and retries transactions on version conflicts, wasting expensive PostGIS `ST_Difference` CPU cycles during peak evening runs.
- **Distributed Locks (Redis Redlock)** introduce an external state system susceptible to split-brain pauses if GC halts occur without monotonic fencing tokens.
- **PostgreSQL `pg_advisory_xact_lock`** serializes spatial mutations inside the database kernel itself and releases automatically upon `COMMIT` or `ROLLBACK`.

### 2.4 On-Device Physiological & Kinematic Modeling Approaches
Flat calorie formulas ($kcal = d \cdot M \cdot 1.036$) ignore hills, walking vs. running mechanics, and smartphone GPS jitter. Combining peer-reviewed physiological equations (ACSM 2021, Minetti 2002 slope polynomial, Mifflin-St Jeor RMR) with a monotone-constrained LightGBM quantile surrogate lets the phone deliver honest `[P10, P50, P90]` calorie estimates in microseconds with zero network dependency.

### 2.5 Cross-Platform Capability Matrix (Table 2.1)

| Capability | Standard Trackers (Strava, Nike) | Grid GPS Games (Ingress, Turf) | Territory Runner |
| :--- | :--- | :--- | :--- |
| **Spatial Model** | Passive 1D polylines | Rigid S2 / H3 grid cells | **Continuous arbitrary 2D organic polygons** |
| **Concurrency** | Independent logs | OCC retries / portal locks | **PostGIS `pg_advisory_xact_lock`** |
| **Offline Mode** | Records track only | Fails without signal | **Clipper2 preview + AES-256 Hive FIFO queue** |
| **Anti-Cheat** | Post-hoc manual flags | Basic speed caps | **Server velocity recalc + cadence sanity + stillness gate** |
| **Privacy** | Client map blur only | None | **Dual-layer: client GPX scrub + server WS suppression** |
| **Defense** | None | Static portal decay | **120-min shield + area-weighted `-15%/day` lazy decay** |
| **Aesthetic** | Cluttered social feed | Neon arcade glare | **Calm Moss (`#A3C586`) + Neutral Obsidian, zero glow** |

### 2.6 Unresolved Operational Gaps in Outdoor Running Apps
1. **Unfair Cross-Sport Competition:** Cycling at $30\text{ km/h}$ covers vastly more territory than running at $10\text{ km/h}$; duels and thresholds must segregate Walking, Running, and Cycling.
2. **Visual & Audio Fatigue:** Neon glow shadows wash out in sunlight and drain OLED batteries, while constant spoken alerts interrupt music. Calm typography, OLED dark surfaces, and 20s-debounced non-vocal cues solve both.
3. **Guilt-Driven Training Plans:** Traditional fitness apps penalize missed days by breaking plans. Shame-free rolling schedules keep recreational runners consistent.

### 2.7 Spatial Geometry & Storage Trade-offs (Table 2.2)

| Representation / Engine | Memory / Speed | Parity & Validity | Project Decision |
| :--- | :--- | :--- | :--- |
| **Discrete Hex Grid (H3/S2)** | Fast lookup | Loses organic run shape | Rejected for territory; used locally (`100m` grid) only for Exploration Fog. |
| **Raw Planar Degrees** | Fast | Up to 34% area distortion | Rejected; replaced by equidistant azimuthal Shoelace & PostGIS `::geography`. |
| **Clipper2 + PostGIS (Used)** | $< 1\text{ ms}$ client / $< 50\text{ ms}$ DB | $< 0.5\%$ area delta | **Adopted** with `1e-13` collinear checks and `2m²`/`10m²` hygiene. |

---

## CHAPTER 3: SYSTEM OBJECTIVES, REQUIREMENTS & FEASIBILITY

### 3.1 Primary Architectural Targets
1. **Authoritative Spatial Integrity:** Guarantee net-new area accounting, shield clipping before union, area-weighted strength decay, and idempotent run submission across both Go memory and PostgreSQL/PostGIS stores.
2. **Offline-First & Crash-Safe Client:** Protect in-progress runs via encrypted Hive crash recovery, safe box quarantine (never deleting unreadable boxes), and exponential-backoff FIFO sync.
3. **Calm, Accessible UI & Smooth 60 FPS Rendering:** Enforce single-accent design tokens, zero colored glow, 48dp touch targets, reduced-motion support, and 2.0x text-scale overflow safety.
4. **Complete High-Value Athletic Suite:** Deliver Saved Loops, Shame-Free Training Plans, Auto-Laps & Pace Bands, Weekly Recaps, Urban Exploration Fog, and Tiered Achievements.

### 3.2 Functional Capability Matrix (FR-1 to FR-10)

| Req. ID | Capability Module | Implemented Runtime Behavior |
| :--- | :--- | :--- |
| **FR-1** | Dynamic Loop & Lasso | Detects self-intersections and accuracy-scaled proximity closures ($25\text{–}50\text{ m}$). |
| **FR-2** | Net-New & Shield Engine | Clips shielded rival land before union; computes `net_new + stolen`; updates weighted strength. |
| **FR-3** | Offline Sync & Recovery | Flushes fixes to `active_run_recovery`; enqueues runs to `unsynced_runs_v2` with UUID keys. |
| **FR-4** | Box Quarantine Safety | Quarantines corrupted Hive boxes with in-app notice; disables Android Auto Backup. |
| **FR-5** | Kinematic Anti-Cheat | Recomputes speed server-side (`25 km/h` run, `10` walk, `45/50` cycle), checks `is_mocked` & cadence. |
| **FR-6** | Social, Duels & Crews | `RUN-XXXXXX` IDs, friend requests, 24h modality-locked duels, crews (max 10), kudos & moderation. |
| **FR-7** | Saved Loops & Plans | Off-route `40 m` alert, equirectangular progress (`F1`), zero-shame 5K/Pace Builder plans (`F2`). |
| **FR-8** | Auto-Laps & Weekly Recap | `1000 m` splits + 20s-debounced pace band cues (`F3`), local 7-day recap card (`F4`). |
| **FR-9** | Exploration & Badges | `100 m` local fog grid with privacy scrubbing (`F5`), Bronze–Platinum wardrobe badges (`F6`). |
| **FR-10** | Dual-Layer Privacy | Scrubs GPX/feed tracks inside `50–2000 m` zones; suppresses WebSocket radar inside zones. |

### 3.3 Non-Functional Benchmarks & Fault-Tolerance SLAs (Table 3.2)

| SLA ID | Attribute | Verification Standard & Engineering Target |
| :--- | :--- | :--- |
| **NFR-1** | Frame Smoothness | Eliminated per-frame `BackdropFilter` blurs; RDP path decimation cuts mini-map vertices $> 95\%$. |
| **NFR-2** | Dart-Go Parity | `< 0.5%` area divergence across 17 shared golden fixtures in `test_fixtures/`. |
| **NFR-3** | Static Cleanliness | `flutter analyze --fatal-warnings` 0 issues; `deprecated_member_use: ignore` removed; `go vet` clean. |
| **NFR-4** | Accessibility | Minimum `48dp` targets, `Semantics` labels, WCAG AA/AAA contrast, zero overflow at `2.0x` text scale. |
| **NFR-5** | Local Privacy | Height, weight, age, calories, steps, avatar, and exploration grid never leave device storage. |
| **NFR-6** | Network Backoff | Exponential retry `2s -> 60s` with $\pm 25\%$ jitter; immediate halt on HTTP `4xx` (`rejected_runs_v1`). |
| **NFR-7** | Build Readiness | Android `targetSdk 36`, `FOREGROUND_SERVICE_LOCATION`, R8 minification + resource shrinking. |
| **NFR-8** | Resource Hygiene | Zero leaked `TextEditingController`s, cancelled FCM stream listeners, bounded WS hub caches. |

### 3.4 Regulatory Context, Privacy & Store Compliance
Territory Runner complies with India's Digital Personal Data Protection (DPDP) Act and GDPR principles: optional body profile metrics remain strictly on-device, friend activity feed sharing (`share_runs_with_friends`) defaults to `OFF`, `DELETE /v1/me` cascades account erasure, and Android `android:allowBackup="false"` prevents unkeyed Hive box restoration. OpenStreetMap tile usage enforces custom User-Agent headers (`com.territoryrunner.app`) and 7-day disk TTLs.

### 3.5 Engineering Feasibility & Risk Mitigation Register (Table 3.3)

| Risk | Observed Failure Mode | Severity | Codebase Fix Implemented |
| :--- | :--- | :--- | :--- |
| **R-1** | Re-running own loop inflated XP/rank | Critical | Server net-new delta (`Area(new) - Area(old)`) + leaderboard ranks by owned `area_sqm`. |
| **R-2** | Unclipped shielded rival caused double ownership | Critical | `ST_Difference` subtracts shielded rival polygons before player `ST_Union`. |
| **R-3** | Corrupted Hive box deleted user run logs | Critical | Replaced `deleteBoxFromDisk` with `BoxQuarantineService` backup + UI notice. |
| **R-4** | `BackdropFilter` blur caused raster jank | High | Replaced `sigmaX/Y: 20` blur in `main.dart` & `run_hud.dart` with `RepaintBoundary` surfaces. |
| **R-5** | Urban traffic overlap in ML anti-cheat | High | Rejected black-box ML on backend; retained deterministic physics (`0%` false bans on runs). |

### 3.6 Stakeholder Workflows & Role-Based Capabilities (Table 3.4)

| Role | Primary Surface | Core Action | Delivered Output |
| :--- | :--- | :--- | :--- |
| **Everyday Runner** | Home & Map HUD | Starts run, follows 5K/Pace plan, closes loop | Optimistic territory, auto-laps, calorie `[P10, P90]`. |
| **Competitive Athlete** | Profile / League / Duels | Challenges friends (`RUN-XXXXXX`), defends weak turf | 24h modality-locked duels, Monday UTC league tiers. |
| **Privacy-Conscious User** | Settings & Privacy Zones | Sets `50–2000 m` home/work exclusion circles | Redacted GPX/feed geometry, suppressed live radar. |
| **Developer / Reviewer** | CLI & Golden Suite | Runs `flutter test`, `go test`, and Demo Mode pacer | 804 Flutter + 11 Go package passes, `0` leaks. |

---

## CHAPTER 4: MULTI-TIER ARCHITECTURE & TECHNOLOGY STACK

### 4.1 Decoupled Four-Tier Application Topology
Territory Runner separates mobile responsiveness from authoritative spatial consensus across four cleanly bounded tiers:
1. **Tier 1 — Flutter Mobile Client (`lib/`):** 13 feature modules (`auth`, `coach`, `gallery`, `gameplay`, `history`, `home`, `map`, `onboarding`, `profile`, `routing`, `security`, `social`, `training`), `Provider` state controllers, `Clipper2` local geometry preview, `flutter_map` OpenStreetMap viewport, and pure-Dart ML tree/weight inference.
2. **Tier 2 — Go Authoritative API & WebSocket Gateway (`backend/`):** Chi v5 HTTP router, token-bucket rate limiters, Firebase RS256 JWT verifier, kinematic anti-cheat engine, Gemini 2.5 Flash AI coach proxy, and `singleflight`-coalesced WebSocket hub.
3. **Tier 3 — Spatial Persistence (`PostgreSQL 16 + PostGIS 3.4` & Hermetic Memory Store):** 18 versioned SQL migration pairs (`000001`–`000018`), GiST spatial indexes, and `pg_advisory_xact_lock` transaction serialization, mirrored by an in-memory store for zero-Docker local development.
4. **Tier 4 — Offline ML Training & Parity Verification (`ml/`, `test_fixtures/`):** Python 3.14 LightGBM & PyTorch CUDA pipelines running on RTX 5070 hardware, exporting SHA-256-verified JSON models and 17 golden parity datasets.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    TERRITORY RUNNER 4-TIER ARCHITECTURE                 │
├─────────────────────────────────────────────────────────────────────────┤
│ [Tier 1: Flutter Client]  MapScreen / RunHud / Home / Profile           │
│   └─ Clipper2 Preview | ZUPT+Kalman | Hive AES-256 | Pure-Dart ML       │
│                             ▲  HTTPS REST + WSS  ▼                      │
│ [Tier 2: Go Backend :8080] Chi Router | RS256 Auth | Anti-Cheat         │
│   └─ pg_advisory_xact_lock | WS Singleflight Hub | FCM v1 | Gemini      │
│                             ▲    pgx/v5 TCP     ▼                       │
│ [Tier 3: Spatial DB]       PostgreSQL 16 + PostGIS 3.4 (GiST Indexes)   │
│   └─ Fallback: Hermetic In-Memory Store (ENV=development)               │
│                             ▲  Offline Export   ▼                       │
│ [Tier 4: Python ML]        LightGBM Calorie Surrogate + PyTorch RTX5070 │
└─────────────────────────────────────────────────────────────────────────┘
```
*Figure 4.1: Decoupled 4-Tier Territory Runner System Architecture & Data Flow.*

### 4.2 Verified Production Technology Stack (Table 4.1)

| Layer | Technology / Library | Version | Verified Project Responsibility |
| :--- | :--- | :--- | :--- |
| **Mobile UI** | Flutter + Dart | 3.47.3 / 3.13.3 | Cross-platform UI, custom painters, 60 FPS HUD, `RepaintBoundary`. |
| **State & Map** | Provider + flutter_map + latlong2 | 6.1.5 / 8.3.2 / 0.10.1 | Reactive `MapRunController`, OSM/CARTO tile rendering. |
| **Client Geo** | clipper2 + maps_toolkit | 0.0.3 / 3.1.0 | Polygon union/difference preview, geodesic distance & area. |
| **Local Storage** | Hive + flutter_secure_storage | 2.2.3 / 1.1.0 | AES-256 encrypted crash recovery, FIFO sync queue, quarantine. |
| **Backend API** | Go + Chi v5 + gorilla/websocket | 1.26.0 / 5.5.0 / 1.5.4 | Authoritative REST handlers, rate limiting, WS presence hub. |
| **Spatial DB** | PostgreSQL + PostGIS + pgx/v5 | 16 / 3.4 / 5.11.0 | `ST_Union`, `ST_Difference`, `ST_MakeValid`, `pg_advisory_xact_lock`. |
| **Auth & Push** | Firebase Auth RS256 + FCM v1 | Custom Go RSA/SHA256 | Zero-SDK Google cert verification & 5s-timeout async push alerts. |
| **ML Pipeline** | Python + PyTorch + LightGBM | 3.14.6 / 2.11+cu128 | RTX 5070 GPU training & SHA-256 JSON tree/weight exports. |

### 4.3 End-to-End Run Conquest & Sync Sequence
1. Athlete starts a run $\rightarrow$ Android `FOREGROUND_SERVICE_LOCATION` + `wakelock_plus` lock GNSS stream; fixes flush to `active_run_recovery`.
2. Crossing an earlier trail triggers lasso snapping or dynamic closure $\rightarrow$ local Clipper2 computes optimistic polygon preview immediately.
3. Athlete holds Finish (`1400 ms` accidental-tap guard) $\rightarrow$ run is persisted into `unsynced_runs_v2` with an idempotent UUID key.
4. `SyncQueueService` sends `POST /v1/runs` $\rightarrow$ Go verifies Firebase RS256 JWT, runs kinematic anti-cheat, acquires `pg_advisory_xact_lock`, clips shielded rivals, unions net-new area, updates area-weighted strength, and commits.
5. Client dequeues the run, reconciles area if a rival claimed overlapping ground first, and dispatches async FCM push + WebSocket `territory_under_attack` alerts.

```
Athlete -> GPS/Hive Recovery -> Clipper2 Preview -> Hold-to-Finish (1400ms)
   -> Hive FIFO Queue -> POST /v1/runs -> Go Anti-Cheat -> pg_advisory_xact_lock
   -> PostGIS Clip Shields & Union -> HTTP 201 -> Async FCM + WS Broadcast
```
*Figure 4.2: End-to-End Run Conquest, Advisory Lock & Async Push Lifecycle.*

### 4.4 Spatial Database Schema & 18 PostGIS Migrations (Table 4.2)

| Table | Primary / Foreign Keys | Spatial & Domain Columns | Key Constraints / Indexes |
| :--- | :--- | :--- | :--- |
| **`users`** | `id` (UUID PK) | `runner_code`, `display_name`, `faction`, `xp`, `share_runs_with_friends` | `UNIQUE(runner_code)` (`RUN-XXXXXX`). |
| **`territories`** | `id` (UUID PK), `owner_id` (FK) | `geom` (MultiPolygon 4326), `area_sqm`, `strength`, `cooldown_until` | `GIST(geom)`, `last_decayed_at`. |
| **`runs`** | `id` (UUID PK), `user_id` (FK) | `idempotency_key`, `area_claimed`, `area_stolen`, `distance_m`, `status` | `UNIQUE(user_id, idempotency_key)`. |
| **`duels`** | `id` (UUID PK), `challenger_id`, `opponent_id` | `metric`, `target_value`, `xp_stake`, `activity_type`, `expires_at` | `uq_duels_active_pair`, `chk_duels_no_self`. |
| **`privacy_zones`**| `id` (UUID PK), `user_id` (FK) | `center_lat`, `center_lon`, `radius_m` (`50–2000m`) | Cascade delete on `DELETE /v1/me`. |
| **`crews` / `feed_kudos`** | `crew_id`, `run_id` | `target_area_sqm`, `reaction` (`kudos/clap/fire/strong`) | `UNIQUE(run_id, user_id)` on kudos. |

### 4.5 RESTful & WebSocket Endpoint Contracts (Table 4.3)

| Method | Endpoint | Purpose | Security / Guard |
| :--- | :--- | :--- | :--- |
| `GET` | `/healthz`, `/readyz`, `/metrics` | Liveness, DB readiness & runtime metrics | Optional `METRICS_TOKEN`. |
| `GET` | `/v1/ws` | Live viewport cells, presence & attack alerts | Bearer JWT / Dev mode. |
| `POST` | `/v1/runs` | Submit run coordinates & motion windows | Rate-limited, idempotent, anti-cheat. |
| `GET` | `/v1/territories` | Bounding-box active territories (`strength > 0`) | Lazy decay evaluated on read. |
| `PUT` | `/v1/me/faction` | Update team name (Unicode NFKC normalized) | 3 changes / 24h rate limit. |
| `PUT` | `/v1/me/privacy-zones` | Configure `50–2000 m` exclusion circles | Redacts feed & suppresses WS radar. |
| `POST` | `/v1/runs/{id}/coach` | Post-run AI debrief (Gemini 2.5 Flash / fallback) | Server-isolated API key. |
| `POST/PUT` | `/v1/friends/*`, `/v1/duels/*` | Friend requests, 24h duels, crews & moderation | Symmetric blocks & anti-abuse bounds. |

### 4.6 Network Resilience, Exponential Backoff & Offline Failover
`SyncQueueService` flushes pending runs on run completion, app foregrounding, and periodic connectivity checks using exponential backoff starting at `2s`, doubling up to `60s` with $\pm 25\%$ jitter. Permanent `4xx` rejections (`422 ANOMALY_REJECTED`, `400 INVALID_LOOP`) halt retries immediately and move the payload to `rejected_runs_v1` so battery and data are never wasted.

### 4.7 Encrypted Hive Storage & Safe Box Quarantine (`T6`)
All sensitive local boxes (`active_run_recovery`, `unsynced_runs_v2`, `rejected_runs_v1`, `run_logs`) use `HiveAesCipher` with a 256-bit key stored in hardware KeyStore/Keychain via `flutter_secure_storage`. Previously, corrupted box open errors called `Hive.deleteBoxFromDisk`, risking permanent workout loss. Phase 1 replaced every destructive call with `BoxQuarantineService`, which moves unreadable `.hive`/`.lock` files to a timestamped quarantine directory, logs once via `AppLogger`, surfaces a calm recovery notice, and keeps the app running. `AndroidManifest.xml` explicitly sets `android:allowBackup="false"` so OS cloud restores cannot desynchronize box files from KeyStore keys.

### 4.8 Real-Time WebSocket Hub with Singleflight Coalescing
In `backend/internal/ws/hub.go`, presence broadcasts take a fast read-lock snapshot of connected clients and release `hub.mu.RUnlock()` before querying database friendships. Concurrent cache misses for the same sender coalesce via `golang.org/x/sync/singleflight`, firing one DB lookup instead of $N$ redundant queries, and `InvalidateFriends(userA, userB)` evicts stale caches immediately on friend accept/remove.

### 4.9 Entity-Relationship Cardinality & Cascade Lifecycle
`users` owns 1:N `territories`, 1:N `runs`, 1:N `privacy_zones`, and 1:N `device_tokens`. Executing `DELETE /v1/me` cascades cleanly across all spatial rows, ensuring complete user data erasure.

---

## CHAPTER 5: COMPUTATIONAL GEOMETRY, BIOMECHANICS & AI/ML

### 5.1 Geodesic Shoelace Area vs. PostGIS Geography Parity
Computing spherical ellipsoidal trigonometry on mobile UI threads at 60 FPS causes frame drops. Instead, Flutter projects polygon vertices onto an equidistant azimuthal tangent plane centered at the loop centroid:
$$x_i = R \cdot (\lambda_i - \lambda_0) \cdot \cos\left(\frac{\phi_i + \phi_0}{2}\right), \quad y_i = R \cdot (\phi_i - \phi_0)$$
$$A = \frac{1}{2} \left| \sum_{i=0}^{n-1} (x_i y_{i+1} - x_{i+1} y_i) \right|$$
Tested across 17 shared golden fixtures (`test_fixtures/`), client Shoelace/Clipper2 and server PostGIS `ST_Area(geom::geography)` agree within $< 0.5\%$ error.

### 5.2 Dynamic GPS-Scaled Loop Closure & Lasso Snapping
When consecutive segment $\overline{P_{n-1}P_n}$ crosses an earlier segment $\overline{P_j P_{j+1}}$, 2D cross-product intersection extracts exact point $\mathbf{P}_{\text{int}}$ and forms closed loop $[\mathbf{P}_{\text{int}}, P_{j+1}, \dots, P_{n-1}, \mathbf{P}_{\text{int}}]$, keeping earlier points as a trailing path so athletes can chain multiple loops in one run. If no direct crossing occurs, proximity scanning uses accuracy-scaled dynamic closure:
$$R_{\text{eff}} = \text{clamp}\left(25.0\text{ m},\ 50.0\text{ m},\ 35.0 + (\text{Accuracy}_m - 10.0) \times 0.4\right)$$

| Parameter | Walking | Running | Cycling |
| :--- | :--- | :--- | :--- |
| **Min Enclosed Area / Perimeter** | $100\text{ m}^2$ / $40\text{ m}$ | $200\text{ m}^2$ / $60\text{ m}$ | $1,000\text{ m}^2$ / $150\text{ m}$ |
| **Max Speed Ceiling** | $10.0\text{ km/h}$ | $25.0\text{ km/h}$ | $45.0\text{–}50.0\text{ km/h}$ |
| **Min XP Capture Floor** | $25.0\text{ m}^2$ | $25.0\text{ m}^2$ | $25.0\text{ m}^2$ |

*Table 5.1: Tri-Modality Athletic Thresholds & Speed Ceilings.*

### 5.3 Net-New Area Accounting, Shield Clipping & Weighted Decay
Phase 1 (`T1`–`T4`) established strict spatial fairness across Go memory, Postgres, and Dart preview:
- **Shield Clipping Before Union:** Overlapping rival territories with `cooldown_until > NOW()` (120-minute shield) are subtracted via `ST_Difference` *before* unioning into the attacker's polygon—eliminating double ownership.
- **Net-New + Stolen Accounting:**
  $$\text{net\_new} = \text{Area}(\text{new\_geom}) - \text{Area}(\text{old\_geom}), \quad \text{gained} = \text{net\_new} + \text{stolen}$$
  XP (`max(5, round(gained / 20))`, capped at `10,000 XP/day`) is awarded only when `gained >= 25 m²`. All-time leaderboards rank by current owned `territories.area_sqm`.
- **Area-Weighted Strength:** Running over a corner of your own territory no longer resets the entire territory to 100%:
  $$\text{Strength}_{\text{new}} = \frac{\text{Strength}_{\text{old}} \cdot A_{\text{undisturbed}} + 100 \cdot (A_{\text{defended}} + A_{\text{new}})}{A_{\text{total}}}$$
  Decay stays $-15.0$ points/day lazily on read, with a 72-hour grace period at $0\%$.

### 5.4 Signal Hygiene: ZUPT, 2D Kalman Filter & Auto-Pause Hysteresis
Raw coordinates pass through a 2D Cartesian Kalman filter ($R = \max(4.0, \sigma_{\text{acc}}^2)$) and a Zero-Velocity Update (ZUPT) gate (`smoothedSpeedKmh < 1.2 km/h` freezes distance accumulation, cutting stationary drift from $+728\text{ m}$ to $0.0\text{ m}$). Signal dropouts $> 15\text{ s}$ segment the buffer without hallucinating lines through buildings. `AutoPauseEngine` uses hysteresis (`< 2.5 km/h` for 3s pauses; `>= 3.0 km/h` resumes) plus a 10s startup grace gate so athletes aren't paused at the starting curb.

### 5.5 Phase 4 High-Value Features (F1–F6)

| Feature | Authority & Storage | Core Engineering & Algorithm |
| :--- | :--- | :--- |
| **F1: Saved Loops** | Local Hive (`saved_loops`) | Equirectangular planar projection, `40.0 m` off-route alert, $\ge 95\%$ completion best time. |
| **F2: Training Plans** | Local Hive (`user_plan_enrollments`) | 8-week *Run/Walk to 5K* (24 sessions) & 4-week *Pace Builder* (12 sessions), zero-shame rollover. |
| **F3: Auto-Laps & Pace** | Local `AutoLapService` | `1,000 m` / `1,609 m` splits, $\pm 10\text{ s/km}$ band, 20s-debounced non-vocal tone + haptic cues. |
| **F4: Weekly Recap** | Local `WeeklyRecapService` | Rolling Mon–Sun summary of non-simulated runs, week-over-week deltas, 0 coordinate leaks. |
| **F5: Exploration Fog** | Local Hive (`exploration_cells`) | $\approx 100\text{ m} \times 100\text{ m}$ grid (`0.0009°`), `30 m` gap interpolation, privacy-zone scrubbed. |
| **F6: Tiered Badges** | Local `TieredAchievementService` | Bronze $\rightarrow$ Silver $\rightarrow$ Gold $\rightarrow$ Platinum milestones unlocking cosmetic avatar wardrobe gear. |

*Table 5.2: Phase 4 High-Value Feature Mechanics (F1–F6).*

### 5.6 Conditional ML Philosophy & GPU Hardware Verification
In Phase 5 (`docs/ML_DECISION.md`), ML was deployed **only where closed-form rules fail under sensor noise**, verified on an **ASUS TUF Gaming A16 (NVIDIA GeForce RTX 5070 Laptop GPU, 8,151 MiB VRAM, CUDA 13.5, PyTorch 2.11.0+cu128)**.

| Domain | Decision | Rationale |
| :--- | :--- | :--- |
| **Calorie Burn Estimation** | **Adopted (LightGBM Quantiles)** | Absorbs GPS Doppler/altitude jitter; monotone `[1,1,1,0,1]`; `0.764 kcal/min` MAE vs `3.518` flat baseline. |
| **Tactical Guardian & Pacing** | **Adopted (PyTorch Residual Net)** | 72,710-param multi-task net trained in `88.46s` on RTX 5070; adapts sprint targets & crate detours. |
| **GPS Anti-Cheat** | **Rejected ML (Physics Kept)** | GeoLife LOUO-CV showed `1.21%` FPR on walkers/cyclists in urban traffic—unacceptable false bans. |
| **Territory Geometry** | **Rejected ML (PostGIS/Clipper2)** | Authoritative boolean geometry requires exact topological validity and `1e-7` degree determinism. |

*Table 5.3: Conditional ML Decision Matrix.*

### 5.7 Calorie Surrogate Quantile Regressor & Tactical Guardian Net
- **Calorie Surrogate (`ml/calories/train_calorie_surrogate.py`):** Trained on 120,000 stratified physiological samples (ACSM + Minetti + Mifflin-St Jeor under realistic sensor noise). Achieves **$0.764\text{ kcal/min}$ MAE** ($78.3\%$ error reduction over flat baseline) and **$83.35\%$ empirical `[P10, P90]` coverage**, verified on startup with SHA-256 `d00dfa74...`.
- **Tactical Guardian Net (`ml/tactical_ai/train_tactical_guardian_net.py`):** Trained 100 epochs on 100,000 samples in **88.46 s** on RTX 5070 (`val_loss = 0.00001`), achieving `0.0043 m/s` sprint pace MAE and `0.0002` ghost quantile multiplier MAE (`SHA-256: 02a828d0...`).

### 5.8 Why Black-Box Anti-Cheat ML Was Rejected in Production
Evaluated across **311,383 real-world windows from 61 users** in Microsoft GeoLife (`ml/reports/eval.md`), LightGBM reached `0.9456` PR-AUC and caught `92.80%` of trains, yet stop-and-go urban buses (`31.04%` recall) overlapped with cycling/running kinematics, while synthetic offset-replay spoofs bypassed ML (`0%–48%`). Therefore, the Go backend enforces deterministic physical ceilings ($25\text{ km/h}$ run, $50\text{ m/s}$ teleport, `is_mocked`, motion window sanity) with zero false-positive bans on rule-compliant athletes.

### 5.9 Geometry Hygiene, Collinear Overlap & Thinness Guards
`backend/internal/geo/intersection.go` uses `1e-13` collinear overlap detection (`T5`) to trim out-and-back spurs, rejects thin slivers with isoperimetric quotient $4\pi A / P^2 < 0.02$ (`"Loop too thin"`), cleans fragments $< 2\text{ m}^2$, fills tiny holes $< 10\text{ m}^2$, and passes property-style invariants (`area(union) >= max(A, B)`).

---

## CHAPTER 6: VISUALIZATION, CASE STUDIES & BENCHMARKS

### 6.1 Evaluation Environment & Client Hardware Matrix
Verification spanned three real environments:
- **Workstation & GPU:** ASUS TUF A16, NVIDIA GeForce RTX 5070 Laptop GPU (8,151 MiB), Python 3.14.6, Flutter 3.47.3 / Dart 3.13.3, Go 1.26.0.
- **Physical Android Phone:** Samsung `SM G990B2` (Android 16, API 36) over wireless ADB (`192.168.1.5:33473`).
- **Android Emulator:** `emulator-5554` (`sdk gphone16k x86 64`, Android 17, API 37) connected via `adb reverse tcp:8081 tcp:8081` to the Go dev server.

### 6.2 Calm Moss & Neutral Obsidian Design System
Phase 3 (`docs/DESIGN.md`) unified the UI around **one accent** (Calm Moss `#A3C586` dark / `#46663A` light) on Neutral Obsidian (`#0D0F11`), stripped all 18 instances of colored/blurred glow shadows, tokenized ~277 inline `fontSize` values into `AppText` and `AppSpacing`, and enforced `48dp` targets.

| Home Dashboard | Map & Territory Defense | Live Athletic HUD | Tools & Calibration |
| :---: | :---: | :---: | :---: |
| <img src="assets/home_screen.png" width="180" /> | <img src="assets/map_screen.png" width="180" /> | <img src="assets/live_run.png" width="180" /> | <img src="assets/tools_sheet.png" width="180" /> |

*Figures 6.1–6.4: Verified Application Screens in Calm Moss & Neutral Obsidian.*

### 6.3 Performance Smoothness Engineering (Phase 2 & UI Polish)
1. **Ramer-Douglas-Peucker Path Decimation (`path_decimator.dart`):** Reduces mini-map polygon vertex counts by $> 95\%$ before canvas painting.
2. **Timer & Ticker Isolation:** Replaced 1-second full-screen `setState` timers with `ValueNotifier<int>` and paused off-screen tab tickers via `TickerMode`.
3. **Eliminated `BackdropFilter` Blur Jank:** Removed `ImageFilter.blur(sigmaX: 20, sigmaY: 20)` from the persistent bottom navigation bar (`main.dart`) and live `RunHud` (`run_hud.dart`), eliminating per-frame `saveLayer` GPU raster stalls over scrolling feeds and OpenStreetMap tiles.
4. **Slow & Smooth Opening Reveal:** Extended `AppIntroGate` (`app_intro_animation.dart`) from `590ms` to `2200ms` with smooth `Curves.easeInOutCubic` loop drawing and `Curves.easeOutCubic` crest/typography reveal (while preserving instant tap-to-skip and reduced-motion bypass).
5. **Onboarding Painter & Tab Polish:** Fixed `shouldRepaint` in `onboarding_screen.dart` to check `oldDelegate.progress != progress`, wrapped Home dashboard cards in `RepaintBoundary`, and added `AnimatedSwitcher` transitions to `ProfilePage`.

### 6.4 Multi-Site & Golden Fixture Parity Case Studies
17 golden fixtures in `test_fixtures/` (`golden_*.json`, `anomaly_vectors.json`, `parity_200_windows.json`) verify identical loop closure, lasso snapping, figure-8 rejection, collinear spur pruning, and `< 0.5%` area agreement across Dart and Go.

### 6.5 Measured Test Suites, Static Analysis & Release Build (Table 6.1)

| Verification Check | Command Executed | Observed Result |
| :--- | :--- | :--- |
| **Dart Formatting** | `dart format --output=none --set-exit-if-changed .` | `Formatted 382 files (0 changed)` |
| **Flutter Static Analysis** | `flutter analyze --fatal-warnings` | `No issues found!` (`deprecated_member_use` ignore removed) |
| **Full Flutter Test Suite** | `flutter test` | **804 / 804 tests passed** (`0` failed) |
| **Go Backend Vet & Tests** | `cd backend; go vet ./...; go test -count=1 ./...` | **11 / 11 Go packages passed** (`0` vet issues) |
| **Android Release Build** | `flutter build apk --release` | Built `app-release.apk` (**72.6 MB**, R8 minified) |
| **Design & Text Scale Lint** | `design_system_lint_test.dart`, `text_scale_overflow_test.dart` | **100% passed** (zero glow, zero overflow at `2.0x`) |

### 6.6 ML Evaluation & Anti-Cheat GeoLife Benchmarks (Table 6.2)

| Model (22 GPS-Only Features) | PR-AUC (95% CI) | Recall @ 1% FPR | Recall @ 5% FPR | ECE | Latency |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Rule Baseline** | `0.9129` | `39.17%` | `53.61%` | `0.1285` | `26.2 µs` |
| **Logistic Regression** | `0.9377` | `47.18%` | `79.37%` | `0.0493` | `24.4 µs` |
| **LightGBM** | **`0.9456`** | **`55.36%`** | **`81.20%`** | **`0.0352`** | `8.9 µs` |
| **1D-CNN + GRU** | `0.9361` | `52.85%` | `79.14%` | `0.0378` | **`4.3 µs`** |

| PR Curves (LOUO-CV) | Calibration Reliability | Confusion Matrices |
| :---: | :---: | :---: |
| <img src="../ml/reports/figures/pr_curves.png" width="220" /> | <img src="../ml/reports/figures/calibration_curves.png" width="220" /> | <img src="../ml/reports/figures/confusion_matrices.png" width="220" /> |

*Figures 6.5–6.7: GPS-Only Anti-Cheat Diagnostic Curves (`ml/reports/figures/`).*

### 6.7 Economy & Balance 4-Week Simulation Results (Table 6.3)

| Athlete Archetype (`scripts/balance_simulation.py`) | Week 1 Net + Stolen | Week 4 Owned Area | Week 4 Strength | Daily XP Avg |
| :--- | :--- | :--- | :--- | :--- |
| **Casual** (2 runs/wk, 3.5 km) | `25,750 m²` | `82,507 m²` (Lvl 6) | `3.2%` (Contestable) | `~150 XP/day` |
| **Daily** (5 runs/wk, 6.0 km) | `163,750 m²` | `541,964 m²` (Lvl 16) | `0.0%` on edges | `~1,100 XP/day` |
| **Power** (7 runs/wk, 12.0 km) | `534,000 m²` | `1,648,607 m²` (Lvl 30) | `8.1%` | `~4,000 XP/day` (`< 10k` cap) |

### 6.8 End-to-End Athlete Workflow Verification on Android Emulator
Live testing on `emulator-5554` connected to the Go dev server (`:8081`) verified the `2.2s` smooth opening animation, guest onboarding, Home dashboard (`Daily quests`, `Structured Training Plans`, `Weekly summary`), Map & Run HUD (`Running/Walking/Cycling`, `5 KM TARGET`, `±5m` GPS accuracy, `Landmark Citadels`), Run Tools sheet (`Virtual pacer`, `Run goals`, `Ghost runner`, `Workout plan`, `Route suggestions`, `Saved loops`, `Low-power display`, `Offline maps`, `Social & duels`, `Runner loadout`, `City exploration`), and Profile tabs (`Profile`, `Teams`, `League`, `Friends`).

### 6.9 Accessibility, 2.0x Text Scaling & Reduced Motion
`test/text_scale_overflow_test.dart` renders 6 core views (Home, HUD, Summary, History, Splits) at `TextScaler.linear(2.0)` on a `390×844` viewport with zero `RenderFlex` overflows. `AppMotion.duration()` collapses transition durations to `Duration.zero` when `MediaQuery.disableAnimations` is active.

---

## CHAPTER 7: DEPLOYMENT INFRASTRUCTURE & SPECIFICATIONS

### 7.1 Server Compute & Spatial Database Sizing (Table 7.1)

| Component | Local Dev / Lab Rig | Recommended Production Server |
| :--- | :--- | :--- |
| **CPU** | 4+ Core x86_64 | 8–16 Core AMD EPYC / Xeon |
| **RAM** | 8–16 GB | 32–64 GB ECC (PostGIS shared buffers) |
| **Database** | Hermetic In-Memory or Docker PostGIS 16 | PostgreSQL 16 + PostGIS 3.4 (Session Mode Pooler `:5432`, `MaxConns: 20`) |
| **Backend Binary** | `go run ./cmd/server` | Multi-stage Alpine/Scratch Docker image (`backend/Dockerfile`) |

### 7.2 Workstation, Mobile & GPU Compatibility Matrix (Table 7.2)

| Target | Minimum Spec | Verified Testing Environment |
| :--- | :--- | :--- |
| **Android Mobile** | Android 13+ (API 33+) | Samsung `SM G990B2` (Android 16) + `emulator-5554` (Android 17, API 37) |
| **ML Training Rig** | Python 3.10+, CPU/GPU | ASUS TUF A16, **NVIDIA RTX 5070 Laptop GPU (8 GB)**, PyTorch 2.11+cu128 |
| **CI Pipeline** | GitHub Actions `ubuntu-latest` | Flutter `3.47.3` pinned + Go `stable` + PostGIS integration container |

### 7.3 Canonical Package Manifest & Runtime Environment (Table 7.3)

| Asset / Dependency | Format / Version | Integrity / Verification |
| :--- | :--- | :--- |
| `calorie_trees.json` | LightGBM JSON (`605 KB`) | SHA-256: `d00dfa749a3b306c6ff22a738573782b012b723f2006e4b0014a90360615da84` |
| `tactical_guardian_weights.json` | PyTorch Multi-Task JSON (`1.5 MB`) | SHA-256: `02a828d01a5a312c974b93765ce46eb5361df8e7344976796013ed8a334d3ff2` |
| `pubspec.yaml` | Flutter SDK `^3.13.2` | `flutter pub get` clean (`clipper2`, `flutter_map`, `hive`, `provider`) |
| `backend/go.mod` | Go `1.26.0` | `go vet` & `go test` clean (`chi/v5`, `pgx/v5`, `golang-migrate`) |

### 7.4 Container Topology & Local Operational Runbook
```bash
# Option A: Full Stack with PostgreSQL 16 + PostGIS 3.4
docker compose up -d
curl http://localhost:8080/healthz

# Option B: Hermetic In-Memory Dev Store (Windows PowerShell, zero Docker)
cd backend; $env:ENV="development"; $env:AUTH_MODE="dev"; go run ./cmd/server

# Flutter Client on Emulator
adb reverse tcp:8081 tcp:8081
flutter run --dart-define=API_BASE_URL=http://localhost:8081
```

### 7.5 Health Diagnostics (`/healthz`, `/readyz`, `/metrics`)
`/healthz` reports liveness, `/readyz` probes active PostGIS connectivity, and `/metrics` (optionally protected by `METRICS_TOKEN`) exposes Prometheus-compatible runtime counters.

### 7.6 Three-Tier Offline Circuit Breaker & Sync Queue Flow
1. **Layer 1 (On-Device Optimistic):** `Clipper2` + `SavedLoopService` + `ExplorationService` + `CalorieModelEngine` execute immediately with zero network wait.
2. **Layer 2 (Encrypted Persistent Queue):** `unsynced_runs_v2` retries with `2s -> 60s` exponential backoff + jitter.
3. **Layer 3 (Permanent Rejection & Quarantine):** `4xx` responses move runs to `rejected_runs_v1`; unreadable Hive boxes quarantine safely via `BoxQuarantineService`.

---

## CHAPTER 8: GOVERNANCE, PRIVACY & SOCIO-ECONOMIC IMPACT

### 8.1 Zero-Knowledge On-Device Biometrics (India DPDP & GDPR)
Optional body weight, height, age, biological gender, step counts, calorie estimates, and avatar gear remain strictly inside local device storage (`SharedPreferences` and Hive). None of these fields are serialized in `POST /v1/runs` or server analytics.

### 8.2 Dual-Layer Privacy Zones & Social Moderation Safeguards
Athletes configure `50–2000 m` exclusion circles around home or work. Coordinates inside active zones are scrubbed before GPX/GeoJSON export or friend feed thumbnails (`geo.MaskPath`), and the WebSocket hub suppresses live `runner_presence` packets while the athlete is inside a privacy zone. Friend sharing defaults to `OFF`, blocking dissolves friendships/duels immediately, and reports log structured moderation categories.

### 8.3 Explicit Simulation Isolation & Fair Play Integrity
Demo Mode runs carry `isSimulated = true`, display an unambiguous HUD chip, are barred from `unsynced_runs_v2`, never hit `POST /v1/runs`, and render a `"Demo run"` badge in local history.

### 8.4 Community Fitness, Duels, Crews & Weekly Leagues
Weekly leagues reset globally every Monday `00:00 UTC` into Diamond (5%), Gold (20%), Silver (35%), and Bronze (40%) tiers. Runners form cooperative Crews (max 10 members), issue 24-hour modality-locked duels (`0–1000 XP` stake), and exchange kudos (`kudos`, `clap`, `fire`, `strong`) on opt-in friend runs.

### 8.5 Security, Auditability & Compliance Controls (Table 8.1)

| STRIDE Threat | System Layer | Implemented Architectural Control |
| :--- | :--- | :--- |
| **Spoofing** | Auth / Anti-Cheat | Firebase RS256 JWT verifier + `is_mocked` flag + server velocity recalculation. |
| **Tampering** | Persistence | Server-authoritative PostGIS mutations + Hive AES-256 + SHA-256 ML checksums. |
| **Repudiation** | API / DB | Unique `(user_id, idempotency_key)` run index + `BoxQuarantineService` audit logs. |
| **Info Disclosure** | Privacy | Dual-layer `50–2000 m` privacy zones + `android:allowBackup="false"`. |
| **Denial of Service** | Gateway / DB | Per-user token-bucket rate limiters + `pg_advisory_xact_lock` + 5s FCM timeout. |
| **Elevation of Priv.** | Social / Faction | NFKC team-name sanitizer (3/day limit) + `chk_duels_no_self` + unique duel index. |

### 8.6 Phased Deployment & Future Ecosystem Extensions
- **Phase 1:** Community beta using Hermetic/PostGIS single-node deployment with Demo Mode enabled for onboarding.
- **Phase 2:** Citywide rollout with hardware-verified accelerometer cadence collection (`ml/data/import_app_traces.py`) to enable Tier 2 ML anti-cheat safely.
- **Phase 3:** Smartwatch wearables sync (Health Connect / HealthKit) and municipal park challenge partnerships.

---

## CHAPTER 9: CONCLUSION, REFERENCES & APPENDICES

### 9.1 Core Engineering Outcomes & Architectural Trade-offs
Territory Runner demonstrates that outdoor athletic tracking can combine 60 FPS mobile responsiveness with strict server-authoritative spatial integrity.
- **Outcome 1 — Fair Territory Accounting:** Net-new area accounting, shield clipping before union, and area-weighted strength prevent duplicate-run farming and double ownership.
- **Outcome 2 — Crash-Safe Offline Resilience:** Encrypted Hive queues, safe box quarantine, and `2s -> 60s` exponential backoff protect athlete data across dead zones and crashes.
- **Outcome 3 — Calm, Verified Delivery:** Single-accent Calm Moss UI with zero glow, `2.2s` smooth opening reveal, 804 passing Flutter tests, 11 passing Go packages, RTX 5070 GPU-verified ML assets, and a compiled 72.6 MB release APK.

### 9.2 System Limitations & Future Investigation Pathways
1. **Synchronized Accelerometer Trace Collection:** Real phone accelerometer+GPS training logs (`ml/data/app_traces/`) currently stand at 0 traces; Tier 2 ML anti-cheat stays disabled until $\ge 30$ multi-user traces are collected.
2. **Docker Live PostGIS in Local Windows CI:** Local Docker daemon was inactive during final sweep; live PostGIS container tests execute on GitHub Actions CI.
3. **Physical Field Timing Telemetry:** Frame raster p95 timings under 120 Hz outdoor runs require physical phone DevTools profiling beyond emulator/unit verification.

### 9.3 Annotated Technical References
[1] ACSM, *ACSM's Guidelines for Exercise Testing and Prescription*, 11th ed., Wolters Kluwer, 2021.  
[2] A. E. Minetti et al., "Energy cost of walking and running at extreme uphill and downhill slopes," *J. Appl. Physiol.*, vol. 93, pp. 1039–1046, 2002.  
[3] M. D. Mifflin et al., "A new predictive equation for resting energy expenditure in healthy individuals," *Am. J. Clin. Nutr.*, 1990.  
[4] J. C. Martin et al., "Validation of a mathematical model for road cycling power," *J. Appl. Biomech.*, 1998.  
[5] D. Douglas and T. Peucker, "Algorithms for the reduction of points required to represent a digitized line," *Cartographica*, 1973.  
[6] PostGIS Project Steering Committee, *PostGIS 3.4 Spatial Database Extension Manual (EPSG:4326 Geography & GiST)*, Refractions Research.  
[7] Angus Johnson, *Clipper2: Polygon Clipping and Offsetting Library*, Open-Source Geometry Engine.  
[8] OpenStreetMap Contributors, *OpenStreetMap Tile Usage Policy & Standard Raster Cartography*, OSM Foundation.  
[9] Microsoft Research Asia, *GeoLife GPS Trajectories Dataset v1.3*, 2012.  
[10] Go Team & Chi Contributors, *Go 1.26 Standard Library & Chi v5 HTTP Router Documentation*.  
[11] Flutter & Dart Teams, *Flutter 3.47 UI Framework & Impeller Rendering Engine Documentation*, Google LLC.  
[12] LightGBM & PyTorch Contributors, *Monotone Quantile Regression & CUDA 12.8 Training Documentation*.

---

## APPENDIX A: MATHEMATICAL SYMBOL LEDGER

| Symbol | Domain / Unit | Definition Inside Territory Runner |
| :--- | :--- | :--- |
| $(\lambda, \phi)$ | Degrees (EPSG:4326) | WGS84 longitude and latitude coordinates. |
| $R_{\text{eff}}$ | Meters (`25.0–50.0 m`) | Accuracy-scaled dynamic loop closure radius. |
| $\text{net\_new}, \text{stolen}$ | Square meters ($\text{m}^2$) | Geodesic new ground gained and rival area carved. |
| $\text{Strength}(t)$ | Percentage (`0–100%`) | Area-weighted territory health decaying at `-15%/day`. |
| $P_{10}, P_{50}, P_{90}$ | `kcal/min` | Monotone calorie burn quantile predictions. |
| $\text{CellLat}, \text{CellLon}$ | Integer Grid Index | Discretized $\approx 100\text{ m}$ local exploration cell IDs. |

---

## APPENDIX B: REAL-WORLD API & WEBSOCKET PAYLOAD SPEC

```json
// POST /v1/runs (Client -> Go Backend)
{
  "idempotency_key": "550e8400-e29b-41d4-a716-446655440000",
  "activity_type": "running",
  "distance_meters": 3120.4,
  "duration_seconds": 1085,
  "coordinates": [{"lat": 29.2104, "lng": 77.0182, "ts": "2026-12-02T04:10:00Z", "acc": 4.8}]
}

// Server -> Client WebSocket Alert (/v1/ws)
{
  "type": "territory_under_attack",
  "attacker_name": "ShadowStrider",
  "area_claimed_sqm": 3500.0,
  "message": "ShadowStrider carved 3,500 m² of your territory"
}
```

---

## APPENDIX C: REGRESSION, PARITY & SECURITY TEST MATRIX

| Check ID | Suite / Command | Scope Covered | Observed Result |
| :--- | :--- | :--- | :--- |
| **TC-01** | `flutter analyze --fatal-warnings` | Full `lib/` and `test/` static check | `No issues found!` |
| **TC-02** | `flutter test` | All unit, widget, theme, motion, F1–F6 tests | `804 / 804 passed` |
| **TC-03** | `go vet ./...; go test -count=1 ./...` | All 11 Go backend packages | `11 / 11 passed` |
| **TC-04** | `test/services/box_quarantine_service_test.dart` | Corrupted Hive box & missing key recovery | `Passed` (zero data deletion) |
| **TC-05** | `test/text_scale_overflow_test.dart` | `2.0x` font scaling on 6 core views (`390×844`) | `Passed` (zero overflow) |
| **TC-06** | `flutter build apk --release` | R8 minified Android production binary | `app-release.apk` (`72.6 MB`) |

---

## APPENDIX D: SOURCE REPOSITORY MODULE DIRECTORY

| Module Path | Layer | Primary Responsibility |
| :--- | :--- | :--- |
| `lib/main.dart` | Flutter Bootstrap | Provider wiring, tab `TickerMode`, `AppIntroGate`, bottom nav. |
| `lib/features/map/controllers/map_run_controller.dart` | Run State | GNSS fixes, ZUPT/Kalman, auto-laps, pace cues, saved loops. |
| `lib/features/gameplay/polygon_enclosure_engine.dart` | Client Geo | Lasso intersection, dynamic closure, Clipper2 preview. |
| `lib/services/box_quarantine_service.dart` | Storage Safety | Safe Hive box quarantine without deleting user runs. |
| `lib/services/calorie_model_engine.dart` | On-Device ML | Pure-Dart LightGBM `[P10, P50, P90]` inference + SHA-256 check. |
| `lib/ui/widgets/app_intro_animation.dart` | Opening Motion | Smooth `2200ms` runner-loop reveal with reduced-motion bypass. |
| `backend/internal/store/postgres.go` | PostGIS Store | `pg_advisory_xact_lock`, shield clipping, net-new & weighted decay. |
| `backend/internal/geo/intersection.go` | Go Geometry | `1e-13` collinear overlap, thinness guard, Shoelace parity. |
| `backend/internal/anticheat/engine.go` | Anti-Cheat | Speed/accel/teleport gates & motion window sanity checks. |
| `backend/internal/ws/hub.go` | WebSocket Hub | `singleflight` friend filtering & privacy zone suppression. |
| `ml/calories/train_calorie_surrogate.py` | ML Training | Stratified physiological dataset & LightGBM quantile export. |
| `ml/tactical_ai/train_tactical_guardian_net.py` | GPU Neural Net | PyTorch RTX 5070 multi-task pacing & detour trainer. |

---

## APPENDIX E: VIVA-VOCE ARCHITECTURAL DESIGN Q&A

| Examiner Question | Concise Technical Answer Grounded in Code |
| :--- | :--- |
| **Why `pg_advisory_xact_lock` instead of OCC or Redis Redlock?** | OCC causes cascading PostGIS `ST_Difference` rollbacks in busy parks; Redis risks split-brain without fencing tokens. `pg_advisory_xact_lock` serializes inside PostgreSQL and auto-releases on `COMMIT`/`ROLLBACK`. |
| **Why subtract shielded rival land *before* player `ST_Union`?** | Skipping rival updates without clipping the attacker's loop creates double ownership of the same ground. Clipping first guarantees disjoint sovereignty. |
| **Why reject black-box ML for GPS anti-cheat?** | GeoLife LOUO-CV (`311,383` windows) showed `1.21%` false positives on legitimate walkers/cyclists in traffic. Deterministic physical ceilings give `0%` false bans on honest athletes. |
| **Why remove `BackdropFilter` blur on the HUD and Bottom Nav?** | `sigma: 20` blur triggers a full GPU `saveLayer` pass every frame over scrolling lists and live map tiles; replacing it with high-opacity `RepaintBoundary` surfaces eliminates raster jank. |
| **How is local workout data protected against corruption or backup leaks?** | `BoxQuarantineService` quarantines unreadable AES-256 Hive boxes instead of deleting them, and `android:allowBackup="false"` prevents restoring boxes without KeyStore keys. |
