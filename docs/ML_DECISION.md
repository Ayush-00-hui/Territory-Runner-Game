# Territory Runner: Machine Learning Decision Record & Hardware Verification (Phase 5)

> **Document Status**: Production Standard  
> **Hardware Target**: ASUS TUF Gaming A16 (NVIDIA GeForce RTX 5070 Laptop GPU)  
> **Evaluation Philosophy**: Conditional ML — deploy ML **only where mathematically and experimentally justified** over analytical equations and deterministic heuristics.

---

## 1. Hardware Verification & GPU Environment

All deep learning pipelines, quantile regression benchmarks, and weight exports are trained on the workstation's dedicated NVIDIA GPU:

| Specification | Hardware Value | Verification Command / Output |
| :--- | :--- | :--- |
| **Workstation Model** | ASUS TUF Gaming A16 | System Chassis Telemetry |
| **Discrete GPU** | **NVIDIA GeForce RTX 5070 Laptop GPU** | `nvidia-smi` |
| **VRAM Capacity** | **8,151 MiB GDDR7** | Device Properties (`8123.75 MB` available) |
| **Driver Version** | `621.40` (WDDM Model) | NVIDIA Display Driver |
| **CUDA UMD / Runtime** | **CUDA 13.5** / PyTorch CUDA 12.8 (`cu128`) | `torch.version.cuda` |
| **Python Runtime** | `Python 3.14.6` | `python --version` |
| **PyTorch Framework** | `torch 2.11.0+cu128` | `torch.cuda.is_available() == True` |
| **Benchmark Speed** | 100 Epochs (100k samples) in **88.46 seconds** | `ml/tactical_ai/train_tactical_guardian_net.py` |

---

## 2. Executive Decision Matrix: ML vs. Heuristic Rules

Every candidate domain in *Territory Runner* was subjected to a rigorous justification gate:

```
                  ┌──────────────────────────────────────────────────┐
                  │ Does the problem have complex nonlinear patterns  │
                  │ where classical closed-form physics fail or      │
                  │ sensor noise degrades analytical accuracy?       │
                  └─────────────────────────┬────────────────────────┘
                                            │
                             ┌──────────────┴──────────────┐
                             │                             │
                            YES                            NO
                             │                             │
              ┌──────────────┴──────────────┐  ┌───────────┴──────────────┐
              │ Is there high-quality       │  │ USE DETERMINISTIC        │
              │ unbiased ground truth       │  │ CLOSED-FORM HEURISTICS:  │
              │ without synthetic leaks?    │  │ • Geometry Boolean Union │
              └──────────────┬──────────────┘  │ • Strict Kinematic Speed │
                             │                 │ • Shield Time Invariants │
              ┌──────────────┴──────────────┐  └──────────────────────────┘
              │                             │
             YES                            NO
              │                             │
┌─────────────┴─────────────┐  ┌────────────┴─────────────┐
│ ADOPT ML (TFLite / Dart)  │  │ REJECT BLACK-BOX ML:     │
│ • Calorie Surrogate       │  │ • Anti-Cheat Anomaly Net │
│   (Quantiles P10-P90)     │  │   (Avoid False Bans on   │
│ • Tactical Guardian       │  │   Athletes in Traffic)   │
│   (Adaptive Sprint Pacing)│  └──────────────────────────┘
└───────────────────────────┘
```

---

## 3. Detailed Component Evaluation

### 3.1 Calorie Burn Estimation: Adopted ML Surrogate Model
- **Status**: **ADOPTED IN PRODUCTION (Pure Dart Decision Trees)**
- **Source Scripts**: `ml/calories/train_calorie_surrogate.py`
- **Model Files**: `assets/models/calorie_trees.json`, `assets/models/calorie_meta.json`
- **Integrity SHA-256**: `d00dfa749a3b306c6ff22a738573782b012b723f2006e4b0014a90360615da84`
- **Dart Runtime**: `lib/services/calorie_model_engine.dart`

#### The Problem with Pure Analytical Equations
Classical exercise science equations (ACSM 2021, Minetti 2002 5th-order slope polynomial) perform well in laboratory treadmill settings with steady speed and calibrated incline. However, on consumer smartphones:
1. GPS Doppler noise causes instantaneous speed reading jitter ($\pm 1\text{–}2\text{ km/h}$).
2. Barometric and GPS altitude drift causes false grade spikes (e.g. reporting $+15\%$ incline on flat pavement).
3. Naive integration of noisy inputs leads to severe cumulative over-estimation of energy expenditure.

#### Why Monotone-Constrained Quantile Regressors Win
- **Monotonicity**: Formally constrained (`monotone_constraints=[1, 1, 1, 0, 1]`) ensuring energy expenditure rate **never decreases** as body mass, speed, or climb rate increases.
- **Uncertainty Quantification**: Predicts $P_{10}$ (conservative), $P_{50}$ (median), and $P_{90}$ (upper bound) quantiles. The HUD shows honest median estimates, and post-run cards show realistic ranges (e.g. `"380–440 kcal (est.)"`).
- **Benchmark Performance (Held-Out Test Set)**:
  - Surrogate $P_{50}$ MAE: **$0.764\text{ kcal/min}$** vs. Legacy Flat Factor MAE: **$3.518\text{ kcal/min}$** (**$78.3\%$ error reduction**).
  - Surrogate MAPE: **$13.43\%$** vs. Legacy Flat Factor MAPE: **$50.96\%$** (**$73.6\%$ improvement**).
  - $[P_{10}, P_{90}]$ Interval Coverage: **$83.35\%$** (calibrated conformal target $\sim 80\%$).
- **Privacy Compliance**: Operates 100% on-device in pure Dart. Height, weight, and biological age are never uploaded to any server or log.

---

### 3.2 GPS Anti-Cheat & Transport Anomaly: Rejected Black-Box ML
- **Status**: **REJECTED IN PRODUCTION (Deterministic Physics Engine Retained)**
- **Evaluation Benchmark**: `ml/reports/eval.md` on Microsoft Research GeoLife Trajectories (311,383 windows across 61 users).

#### Rationale for Rejection
1. **The Urban Traffic Overlap Problem**:
   - In dense metropolitan environments, motorized traffic (buses, city cars, delivery mopeds) in stop-and-go congestion frequently moves at velocities between $10\text{ km/h}$ and $25\text{ km/h}$.
   - These speed profiles directly overlap with sprint runners and athletic cyclists.
2. **False Positive Disaster on Legitimate Athletes**:
   - At a 1% False Positive Rate (FPR) operating point, machine learning models (LightGBM, 1D-CNN + GRU) fail to detect $39\%\text{–}69\%$ of urban bus/car trips, while still falsely flagging $\sim 1.2\%$ of legitimate athletic runners.
   - In a server-authoritative territory game, **a 1% false ban rate means hundreds of honest athletes having their legitimate workouts wrongfully rejected**.
3. **Adversarial Vulnerability**:
   - When tested against synthetic GPS attacks (`ml/data/generate_spoofs.py`), complex neural models collapsed to $0\%\text{–}48\%$ detection on offset replay attacks and timestamp stretching.
4. **Authoritative Server Invariant**:
   - The Go backend retains deterministic physical thresholds:
     - Hard speed cutoffs: $25.0\text{ km/h}$ for running, $45.0\text{ km/h}$ for cycling.
     - Teleportation jump rejection: $> 50.0\text{ m/s}$ ($180\text{ km/h}$).
     - Mock provider and simulated flag checks: HTTP 400 rejection.
   - Deterministic rules provide complete explainability, 0% false positives on rule-compliant athletes, and sub-microsecond server evaluation.

---

### 3.3 Tactical Guardian & Adaptive Incursions: Adopted Multi-Task Net
- **Status**: **ADOPTED AS PRE-TRAINED COMPACT WEIGHT MATRIX**
- **Source Scripts**: `ml/tactical_ai/train_tactical_guardian_net.py`
- **Model Files**: `assets/models/tactical_guardian_weights.json`, `assets/models/tactical_guardian_meta.json`
- **Integrity SHA-256**: `02a828d01a5a312c974b93765ce46eb5361df8e7344976796013ed8a334d3ff2`
- **Architecture**: Deep Residual Multi-Task Network (72,710 parameters) trained on RTX 5070 GPU.

#### Why ML is Justified Here
Athletic game difficulty balancing is inherently multidimensional:
- Pacing an incursion sprint target requires balancing current velocity, historical running pace, terrain slope, accumulated cardiovascular fatigue, and interval duration.
- A static sprint target (e.g. "Sprint at 18 km/h for 45s") causes newer athletes to drop out or risk injury, while under-challenging advanced runners.
- The multi-task network predicts:
  1. **Optimal Sprint Pace Target**: $\text{MAE} = 0.0043\text{ m/s}$.
  2. **Max Sustainable Sprint Duration**: $\text{MAE} = 0.0529\text{ s}$.
  3. **Optimal Crate Detour Distance**: $\text{MAE} = 0.0880\text{ m}$.
  4. **Ghost Runner Pacing Quantiles ($P_{10}, P_{50}, P_{90}$)**: $\text{MAE} = 0.0002$.
- The resulting JSON weight matrix ($1.5\text{ MB}$) runs locally with zero C++ or native runtime dependencies.

---

### 3.4 Spatial Computational Geometry: Rejected ML
- **Status**: **REJECTED FOR ML (Deterministic PostGIS & Clipper Engine Retained)**
- **Rationale**:
  - Territory polygon union, difference, and intersection are authoritative consensus operations.
  - Applying neural networks or learned approximations to polygon geometry introduces topological invalidity (self-intersections, slivers, disconnected holes) and non-deterministic floating-point discrepancies between client and server.
  - Strict computational geometry with exact coordinate rounding ($10^{-7}$ degrees) guarantees 100% Dart-Go engine parity.

---

## 4. Summary of Model Asset Registry

| Model Asset | Format | Size | SHA-256 Digest | Deployment Target |
| :--- | :--- | :--- | :--- | :--- |
| `calorie_trees.json` | LightGBM JSON | 605 KB | `d00dfa749a3b306c6ff22a738573782b012b723f2006e4b0014a90360615da84` | Pure Dart Client |
| `calorie_meta.json` | JSON Metadata | 3.6 KB | Verified in Engine | Pure Dart Client |
| `tactical_guardian_weights.json` | Multi-Task Weights | 1.5 MB | `02a828d01a5a312c974b93765ce46eb5361df8e7344976796013ed8a334d3ff2` | Pure Dart Client |
| `tactical_guardian_meta.json` | JSON Metadata | 1.6 KB | Verified in Engine | Pure Dart Client |

All deployed models operate offline-first with zero telemetry leakage and full cryptographic verification at application startup.
