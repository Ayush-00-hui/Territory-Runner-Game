import os
import json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as patches
from matplotlib.patches import FancyBboxPatch, Polygon

os.makedirs('report_output/figures', exist_ok=True)

plt.rcParams['font.family'] = 'DejaVu Sans'
plt.rcParams['axes.edgecolor'] = '#444444'
plt.rcParams['axes.linewidth'] = 0.8

DARK_NAVY = '#1F4E78'
STEEL_BLUE = '#365F91'
SOFT_BLUE = '#D9E2F3'
SOFT_GREEN = '#E2EFDA'
MOSS_GREEN = '#46663A'
LIGHT_AMBER = '#FFF2CC'
AMBER_EDGE = '#BF9000'
SOFT_RED = '#FCE4D6'
RED_EDGE = '#C55A11'
SLATE = '#F2F4F8'

def draw_box(ax, x, y, w, h, title, body='', fc=SOFT_BLUE, ec=STEEL_BLUE, title_color='#102A43', lw=1.4, fontsize_t=9.5, fontsize_b=8.0):
    box = FancyBboxPatch((x, y), w, h, boxstyle='round,pad=0.012,rounding_size=0.018',
                         facecolor=fc, edgecolor=ec, linewidth=lw)
    ax.add_patch(box)
    if body:
        ax.text(x + w/2, y + h*0.74, title, ha='center', va='center', fontsize=fontsize_t, fontweight='bold', color=title_color)
        ax.text(x + w/2, y + h*0.33, body, ha='center', va='center', fontsize=fontsize_b, color='#222222', linespacing=1.25)
    else:
        ax.text(x + w/2, y + h/2, title, ha='center', va='center', fontsize=fontsize_t, fontweight='bold', color=title_color)

def draw_arrow(ax, x1, y1, x2, y2, label='', color='#333333', style='-|>', lw=1.4, rad=0.0, lx=None, ly=None):
    ax.annotate('', xy=(x2, y2), xytext=(x1, y1),
                arrowprops=dict(arrowstyle=style, color=color, lw=lw, shrinkA=2, shrinkB=2,
                                connectionstyle=f'arc3,rad={rad}'))
    if label:
        mx = lx if lx is not None else (x1 + x2)/2
        my = ly if ly is not None else (y1 + y2)/2 + 0.016
        ax.text(mx, my, label, ha='center', va='center', fontsize=7.8,
                color='#111111', bbox=dict(boxstyle='round,pad=0.18', facecolor='white', edgecolor='#CCCCCC', lw=0.6, alpha=0.95))

# ------------------------------------------------------------------
# FIGURE 1.1: Naive Raw Area Crediting vs Net-New + Shield Clipping
# ------------------------------------------------------------------
def make_fig_1_1():
    fig, axes = plt.subplots(1, 2, figsize=(10.5, 4.4), dpi=240)
    for ax in axes:
        ax.set_xlim(0, 10)
        ax.set_ylim(0, 8)
        ax.set_aspect('equal')
        ax.axis('off')

    ax = axes[0]
    ax.set_title('(a) Naive Raw-Area Loop Accounting (Flawed)', fontsize=10.5, fontweight='bold', color='#8B0000', pad=8)
    ax.add_patch(patches.Rectangle((0.3, 0.3), 9.4, 7.4, facecolor='#FAFAFA', edgecolor='#CCCCCC', lw=1.0))
    ax.add_patch(patches.Rectangle((1.2, 2.0), 4.8, 4.2, facecolor='#BDD7EE', edgecolor='#2F5597', lw=1.6, alpha=0.8))
    ax.add_patch(patches.Rectangle((1.2, 2.0), 4.8, 4.2, facecolor='none', edgecolor='#C00000', lw=2.2, linestyle='--'))
    ax.add_patch(patches.Rectangle((4.8, 2.5), 3.6, 3.2, facecolor='#FCE4D6', edgecolor='#C55A11', lw=1.6, alpha=0.8))
    ax.add_patch(patches.Rectangle((4.8, 2.5), 1.2, 3.2, facecolor='#D9B3FF', edgecolor='#7030A0', lw=1.8, hatch='//', alpha=0.75))
    ax.text(2.9, 4.8, 'Existing Own Turf\n10,000 m²', ha='center', va='center', fontsize=8.5, fontweight='bold', color='#1F4E78')
    ax.text(7.35, 4.1, 'Shielded Rival\n(Cooldown Active)', ha='center', va='center', fontsize=8.2, fontweight='bold', color='#833C0C')
    ax.text(5.4, 4.1, 'Double\nOwned!', ha='center', va='center', fontsize=7.5, fontweight='bold', color='#4B0082',
            bbox=dict(boxstyle='round,pad=0.2', facecolor='white', edgecolor='#7030A0', lw=0.7, alpha=0.92))
    ax.text(5.0, 1.0, 'Bugs: (1) Repeating same block credits +10,000 m² again\n(2) Shielded rival overlap owned by both users simultaneously',
            ha='center', va='center', fontsize=7.8, color='#8B0000',
            bbox=dict(boxstyle='round,pad=0.3', facecolor='#FFF0F0', edgecolor='#E0B4B4'))

    ax = axes[1]
    ax.set_title('(b) Territory Runner Authoritative Engine (Verified)', fontsize=10.5, fontweight='bold', color=MOSS_GREEN, pad=8)
    ax.add_patch(patches.Rectangle((0.3, 0.3), 9.4, 7.4, facecolor='#FAFAFA', edgecolor='#CCCCCC', lw=1.0))
    ax.add_patch(patches.Rectangle((0.9, 2.2), 3.4, 4.0, facecolor='#BDD7EE', edgecolor='#2F5597', lw=1.6, alpha=0.8))
    ax.add_patch(patches.Rectangle((3.0, 2.2), 2.8, 4.0, facecolor='#C6E0B4', edgecolor=MOSS_GREEN, lw=1.6, alpha=0.85))
    ax.add_patch(patches.Rectangle((3.0, 2.2), 1.3, 4.0, facecolor='#D9E2F3', edgecolor='#2F5597', lw=1.2, hatch='..', alpha=0.85))
    ax.add_patch(patches.Rectangle((5.8, 2.5), 3.2, 3.2, facecolor='#FCE4D6', edgecolor='#C55A11', lw=2.0, alpha=0.9))
    ax.text(1.95, 4.2, 'Existing Turf\nArea(old)', ha='center', va='center', fontsize=8.2, fontweight='bold', color='#1F4E78')
    ax.text(3.65, 4.2, 'Defense\nRe-run\n(0 net,\n->100%)', ha='center', va='center', fontsize=7.2, fontweight='bold', color='#1F4E78',
            bbox=dict(boxstyle='round,pad=0.22', facecolor='white', edgecolor='#2F5597', lw=0.7, alpha=0.92))
    ax.text(5.05, 4.2, 'Net-New\nExpansion\n+ Stolen\n(XP Earned)', ha='center', va='center', fontsize=7.7, fontweight='bold', color='#274E13')
    ax.text(7.4, 4.1, 'Shielded Rival\nClipped First\nvia ST_Difference', ha='center', va='center', fontsize=8.0, fontweight='bold', color='#833C0C')
    ax.text(5.0, 1.0, 'Guarantees: net_new = Area(new_geom) - Area(old_geom)\nShielded regions subtracted BEFORE player ST_Union',
            ha='center', va='center', fontsize=7.8, color='#274E13',
            bbox=dict(boxstyle='round,pad=0.3', facecolor='#F0FFF0', edgecolor='#B4D9B4'))

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_1_1_net_accounting.png', dpi=240, bbox_inches='tight')
    plt.close()

# ------------------------------------------------------------------
# FIGURE 4.1: Decoupled 4-Tier Architecture (Clean spacing + side ML arrow)
# ------------------------------------------------------------------
def make_fig_4_1():
    fig, ax = plt.subplots(figsize=(10.8, 6.4), dpi=240)
    ax.set_xlim(0, 1.05)
    ax.set_ylim(0, 1)
    ax.axis('off')

    ax.text(0.50, 0.96, 'Territory Runner: Decoupled 4-Tier System Architecture', ha='center', va='center',
            fontsize=12.5, fontweight='bold', color=DARK_NAVY)

    # Tier 1
    ax.add_patch(patches.Rectangle((0.03, 0.70), 0.91, 0.22, facecolor='#EEF3FA', edgecolor=STEEL_BLUE, lw=1.6))
    ax.text(0.045, 0.90, 'TIER 1: FLUTTER MOBILE CLIENT (Dart 3.13 / Flutter 3.47.3)', fontsize=9.3, fontweight='bold', color=DARK_NAVY, va='top')
    draw_box(ax, 0.05, 0.72, 0.20, 0.125, 'UI & Calm Design System', 'Home, Map HUD, Profile, Social\nCalm Moss #A3C586 | Zero Glow\n48dp Targets & 2.0x Scaling', fc='white', fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.27, 0.72, 0.21, 0.125, 'Telemetry & Geo Preview', 'SpeedSmoothing + 2D Kalman\nZUPT (<1.2 km/h) | AutoPause\nClipper2 Optimistic Polygon', fc='white', fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.50, 0.72, 0.21, 0.125, 'Encrypted Hive & Quarantine', 'active_run_recovery | unsynced_v2\nAES-256 Hardware KeyStore\nBoxQuarantineService Safe Recovery', fc='white', fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.73, 0.72, 0.19, 0.125, 'On-Device Pure-Dart ML', 'CalorieModelEngine (LightGBM P10/50/90)\nTacticalGuardianNet (72,710 params)\nSHA-256 Verified | 0 Biometric Upload', fc=SOFT_GREEN, ec=MOSS_GREEN, fontsize_t=8.3, fontsize_b=7.1)

    # Tier 2
    ax.add_patch(patches.Rectangle((0.03, 0.41), 0.91, 0.22, facecolor='#F6F9F2', edgecolor=MOSS_GREEN, lw=1.6))
    ax.text(0.045, 0.61, 'TIER 2: GO AUTHORITATIVE API & REAL-TIME GATEWAY (Go 1.27 / Chi v5)', fontsize=9.3, fontweight='bold', color=MOSS_GREEN, va='top')
    draw_box(ax, 0.05, 0.43, 0.20, 0.125, 'Chi v5 & Security Gate', 'Bearer RS256 Firebase JWT\n2 MB Max Body | NFKC Check\nPer-User Token Rate Limiter', fc='white', ec=MOSS_GREEN, fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.27, 0.43, 0.21, 0.125, 'Kinematic Anti-Cheat & Geo', 'detector.go (Run 25 / Walk 10 / Cycle 50)\nintersection.go (1e-13 Collinear)\nIsoperimetric Guard (4piA/P^2 >= 0.02)', fc='white', ec=MOSS_GREEN, fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.50, 0.43, 0.21, 0.125, 'WebSocket Singleflight Hub', '/v1/ws Live Presence & Alerts\ngolang.org/x/sync/singleflight\n5s Delay & Privacy Zone Suppression', fc='white', ec=MOSS_GREEN, fontsize_t=8.3, fontsize_b=7.1)
    draw_box(ax, 0.73, 0.43, 0.19, 0.125, 'Async FCM & Coach Proxy', 'HTTP v1 Push (5s Context Timeout)\nGemini 2.5 Flash Debrief Proxy\nPrometheus /metrics & /readyz', fc='white', ec=MOSS_GREEN, fontsize_t=8.3, fontsize_b=7.1)

    # Tier 3 & Tier 4 (extra header margin)
    ax.add_patch(patches.Rectangle((0.03, 0.145), 0.56, 0.19, facecolor=LIGHT_AMBER, edgecolor=AMBER_EDGE, lw=1.6))
    ax.text(0.045, 0.32, 'TIER 3: SPATIAL PERSISTENCE (PostgreSQL 16 + PostGIS 3.4)', fontsize=9.0, fontweight='bold', color='#7F6000', va='top')
    draw_box(ax, 0.05, 0.165, 0.27, 0.10, 'Authoritative PostGIS (pgx/v5)', '18 Versioned Migrations | GiST(geom)\npg_advisory_xact_lock | ST_Difference/Union', fc='white', ec=AMBER_EDGE, fontsize_t=8.1, fontsize_b=7.0)
    draw_box(ax, 0.34, 0.165, 0.23, 0.10, 'Hermetic Memory Store', 'Zero-Docker Dev Parity Engine\nIdentical Net-New & Decay Rules', fc='white', ec=AMBER_EDGE, fontsize_t=8.1, fontsize_b=7.0)

    ax.add_patch(patches.Rectangle((0.62, 0.145), 0.32, 0.19, facecolor=SOFT_RED, edgecolor=RED_EDGE, lw=1.6))
    ax.text(0.635, 0.32, 'TIER 4: OFFLINE ML & PARITY', fontsize=9.0, fontweight='bold', color='#833C0C', va='top')
    draw_box(ax, 0.64, 0.165, 0.28, 0.10, 'PyTorch CUDA 12.8 & LightGBM', 'RTX 5070 Training | GeoLife LOUO-CV\n17 Shared Dart/Go Golden Fixtures', fc='white', ec=RED_EDGE, fontsize_t=8.1, fontsize_b=7.0)

    draw_arrow(ax, 0.35, 0.70, 0.35, 0.635, 'HTTPS JSON + Idempotency UUID / WSS', color=DARK_NAVY, lx=0.35, ly=0.665)
    draw_arrow(ax, 0.30, 0.41, 0.30, 0.34, 'SQL / pg_advisory_xact_lock (TCP :5432)', color='#7F6000', lx=0.30, ly=0.375)
    # Route Tier 4 -> Tier 1 cleanly outside the right margin
    ax.annotate('', xy=(0.925, 0.78), xytext=(0.925, 0.24),
                arrowprops=dict(arrowstyle='-|>', color=RED_EDGE, lw=1.5, connectionstyle='arc3,rad=0.22'))
    ax.text(0.99, 0.52, 'SHA-256\nModel JSON\n(605 KB +\n1.51 MB)', ha='center', va='center', fontsize=7.6, fontweight='bold', color=RED_EDGE,
            bbox=dict(boxstyle='round,pad=0.22', facecolor='white', edgecolor=RED_EDGE, lw=0.7))

    ax.text(0.49, 0.06, 'Privacy & Isolation Boundary: User mass, age, height, calories, exploration cells, and Demo Mode tracks never enter Tier 2 REST mutations.',
            ha='center', va='center', fontsize=8.4, style='italic', color='#333333',
            bbox=dict(boxstyle='round,pad=0.32', facecolor=SLATE, edgecolor='#BBBBBB'))

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_4_1_architecture.png', dpi=240, bbox_inches='tight')
    plt.close()

# ------------------------------------------------------------------
# FIGURE 5.1: Loop Geometry (Cleaned text placement)
# ------------------------------------------------------------------
def make_fig_5_1():
    fig, axes = plt.subplots(1, 3, figsize=(11.0, 3.9), dpi=240)
    for ax in axes:
        ax.set_xlim(0, 10)
        ax.set_ylim(0, 10)
        ax.set_aspect('equal')
        ax.axis('off')

    ax = axes[0]
    ax.set_title('(a) Self-Intersection Lasso Split', fontsize=9.8, fontweight='bold', color=DARK_NAVY)
    ax.add_patch(patches.Rectangle((0.3, 0.3), 9.4, 9.4, facecolor='#FAFAFA', edgecolor='#CCCCCC'))
    poly_pts = np.array([[4.0, 4.0], [7.8, 3.2], [8.5, 7.5], [5.2, 8.5], [2.5, 6.2], [4.0, 4.0]])
    ax.add_patch(Polygon(poly_pts, closed=True, facecolor='#C6E0B4', edgecolor=MOSS_GREEN, lw=2.0, alpha=0.85))
    ax.plot([1.2, 2.6, 4.0], [1.6, 2.8, 4.0], color='#2F5597', lw=2.2, linestyle='--')
    ax.plot([4.0, 7.8, 8.5, 5.2, 2.5, 4.0], [4.0, 3.2, 7.5, 8.5, 6.2, 4.0], color=MOSS_GREEN, lw=2.2)
    ax.scatter([4.0], [4.0], color='#C00000', s=70, zorder=5)
    ax.text(5.3, 2.55, 'P_int (Cross-Prod)', ha='center', fontsize=7.6, fontweight='bold', color='#C00000',
            bbox=dict(boxstyle='round,pad=0.18', facecolor='white', edgecolor='#C00000', lw=0.6))
    ax.text(1.7, 3.7, 'Trailing\nPath', ha='center', fontsize=7.6, fontweight='bold', color='#2F5597')
    ax.text(5.5, 6.2, 'Extracted\nClosed Loop', ha='center', fontsize=8.2, fontweight='bold', color='#274E13')
    ax.text(5.0, 0.95, 'Allows chaining multiple loops\nin a single continuous run', ha='center', fontsize=7.5)

    ax = axes[1]
    ax.set_title('(b) Accuracy-Scaled Proximity Snap', fontsize=9.8, fontweight='bold', color=DARK_NAVY)
    ax.add_patch(patches.Rectangle((0.3, 0.3), 9.4, 9.4, facecolor='#FAFAFA', edgecolor='#CCCCCC'))
    ax.add_patch(patches.Circle((3.2, 3.4), 1.65, facecolor='#D9E2F3', edgecolor=STEEL_BLUE, lw=1.6, linestyle='--', alpha=0.65))
    ax.plot([3.2, 7.2, 8.2, 6.5, 3.5, 2.4], [3.4, 3.0, 6.8, 8.4, 7.2, 4.3], color=MOSS_GREEN, lw=2.2, marker='o', markersize=4)
    ax.scatter([3.2], [3.4], color='#1F4E78', s=60, zorder=5)
    ax.scatter([2.4], [4.3], color='#C55A11', s=60, zorder=5)
    ax.annotate('', xy=(3.2, 3.4), xytext=(2.4, 4.3), arrowprops=dict(arrowstyle='<->', color='#C55A11', lw=1.4))
    ax.text(5.9, 1.95, 'R_eff = clamp(25, 50,\n35 + (acc - 10)*0.4)', ha='center', fontsize=7.5, color=DARK_NAVY,
            bbox=dict(boxstyle='round,pad=0.22', facecolor='white', edgecolor=STEEL_BLUE))
    ax.text(5.0, 0.85, 'Closes without screen tap\nwhen returning near start vertex', ha='center', fontsize=7.5)

    ax = axes[2]
    ax.set_title('(c) Thinness & Collinear Guards', fontsize=9.8, fontweight='bold', color=DARK_NAVY)
    ax.add_patch(patches.Rectangle((0.3, 0.3), 9.4, 9.4, facecolor='#FAFAFA', edgecolor='#CCCCCC'))
    sliver = np.array([[1.4, 7.5], [8.6, 7.9], [8.6, 8.2], [1.4, 7.8]])
    ax.add_patch(Polygon(sliver, closed=True, facecolor='#FCE4D6', edgecolor='#C00000', lw=1.5))
    ax.text(5.0, 6.6, 'Rejected Thin Sliver\n4*pi*A / P² < 0.02 ("Loop too thin")', ha='center', fontsize=7.6, color='#8B0000')
    ax.plot([1.5, 8.2], [4.3, 4.3], color='#2F5597', lw=3.0)
    ax.plot([8.2, 4.5], [4.38, 4.38], color='#C55A11', lw=2.0, linestyle='--')
    ax.text(5.0, 3.3, 'Collinear Out-and-Back Spur\nTrimmed via 1e-13 Cross-Prod', ha='center', fontsize=7.6, color='#1F4E78')
    ax.text(5.0, 1.3, 'DB Sliver Cleanup:\nArea < 2 m² dropped; Holes < 10 m² filled', ha='center', fontsize=7.5,
            bbox=dict(boxstyle='round,pad=0.22', facecolor='#F0FFF0', edgecolor=MOSS_GREEN))

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_5_1_loop_geometry.png', dpi=240, bbox_inches='tight')
    plt.close()

# ------------------------------------------------------------------
# FIGURE 5.2: Signal Hygiene & Offline Sync State Flow (Clean curved bottom arrow)
# ------------------------------------------------------------------
def make_fig_5_2():
    fig, ax = plt.subplots(figsize=(10.5, 5.1), dpi=240)
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis('off')
    ax.text(0.5, 0.94, 'Client Signal Hygiene Pipeline & 3-Tier Offline Recovery State Flow',
            ha='center', va='center', fontsize=11.5, fontweight='bold', color=DARK_NAVY)

    ax.text(0.04, 0.85, 'A. Real-Time GNSS Signal Hygiene (1 Hz Active Run)', fontsize=9.0, fontweight='bold', color=MOSS_GREEN)
    draw_box(ax, 0.04, 0.63, 0.19, 0.18, '1. Accuracy Gate', 'SpeedSmoothingPipeline\nDrop fixes acc > 30m\n4s rolling weighted filter', fc=SOFT_BLUE, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.27, 0.63, 0.21, 0.18, '2. Auto-Pause Hysteresis', 'Pause < 2.5 km/h for 3s\nResume >= 3.0 km/h\n10s startup curb grace', fc=LIGHT_AMBER, ec=AMBER_EDGE, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.52, 0.63, 0.22, 0.18, '3. 2D Kalman + ZUPT', 'Local tangent [x, y, vx, vy]\nFreeze dist if v < 1.2 km/h\nCuts +728m drift to 0.0m', fc=SOFT_GREEN, ec=MOSS_GREEN, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.78, 0.63, 0.18, 0.18, '4. Gap Segmentation', 'Dropouts > 15s split path\nNo chord hallucination\nacross tunnels/buildings', fc=SLATE, fontsize_t=8.4, fontsize_b=7.1)
    draw_arrow(ax, 0.23, 0.72, 0.27, 0.72, color=DARK_NAVY)
    draw_arrow(ax, 0.48, 0.72, 0.52, 0.72, color=DARK_NAVY)
    draw_arrow(ax, 0.74, 0.72, 0.78, 0.72, color=DARK_NAVY)

    ax.text(0.04, 0.50, 'B. AES-256 Hive Persistence, Backoff Sync & Safe Box Quarantine', fontsize=9.0, fontweight='bold', color='#833C0C')
    draw_box(ax, 0.04, 0.19, 0.21, 0.25, 'Encrypted Hive Boxes', 'active_run_recovery\nunsynced_runs_v2\nandroid:allowBackup="false"\n256-bit KeyStore cipher', fc=SOFT_BLUE, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.30, 0.19, 0.22, 0.25, 'BoxQuarantineService', 'If unreadable on open:\nMove .hive/.lock to backup\nPreserve evidence + notify\nNEVER deleteBoxFromDisk', fc=SOFT_GREEN, ec=MOSS_GREEN, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.57, 0.19, 0.21, 0.25, 'Backoff Sync Queue', 'Transient 5xx/408/429:\n2s -> 60s (+/-25% jitter)\nFIFO drain on resume &\nnetwork reconnect', fc=LIGHT_AMBER, ec=AMBER_EDGE, fontsize_t=8.4, fontsize_b=7.1)
    draw_box(ax, 0.82, 0.19, 0.15, 0.25, 'Permanent 4xx', 'ANOMALY / LOOP:\nHalt retry at once\nArchive to\nrejected_runs_v1', fc=SOFT_RED, ec=RED_EDGE, fontsize_t=8.4, fontsize_b=7.1)
    draw_arrow(ax, 0.25, 0.31, 0.30, 0.31, 'Err', color='#C00000', lx=0.275, ly=0.35)
    # Orthogonal route below boxes for Enqueue Run so it NEVER touches BoxQuarantineService!
    ax.plot([0.145, 0.145, 0.675, 0.675], [0.18, 0.08, 0.08, 0.18], color=DARK_NAVY, lw=1.5)
    ax.annotate('', xy=(0.675, 0.19), xytext=(0.675, 0.13), arrowprops=dict(arrowstyle='-|>', color=DARK_NAVY, lw=1.5))
    ax.text(0.41, 0.08, 'Enqueue Completed Run (UUID Idempotency Key)', ha='center', va='center', fontsize=7.8, fontweight='bold', color=DARK_NAVY,
            bbox=dict(boxstyle='round,pad=0.2', facecolor='white', edgecolor=STEEL_BLUE, lw=0.7))
    draw_arrow(ax, 0.78, 0.31, 0.82, 0.31, '4xx', color='#C00000', lx=0.80, ly=0.35)

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_5_2_signal_offline.png', dpi=240, bbox_inches='tight')
    plt.close()

# ------------------------------------------------------------------
# FIGURE 5.3: Conditional On-Device ML Architecture (Calorie + TacticalGuardianNet)
# ------------------------------------------------------------------
def make_fig_5_3():
    fig, ax = plt.subplots(figsize=(10.5, 4.7), dpi=240)
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis('off')
    ax.text(0.5, 0.94, 'On-Device Pure-Dart Machine Learning Inference Topologies', ha='center', va='center',
            fontsize=11.5, fontweight='bold', color=DARK_NAVY)

    # Left: Calorie Surrogate
    ax.add_patch(patches.Rectangle((0.03, 0.10), 0.44, 0.77, facecolor='#F6F9F2', edgecolor=MOSS_GREEN, lw=1.5))
    ax.text(0.25, 0.82, 'A. Calorie Surrogate Ensemble (LightGBM)', ha='center', fontsize=9.5, fontweight='bold', color=MOSS_GREEN)
    draw_box(ax, 0.06, 0.61, 0.38, 0.15, '5 Kinematic Inputs (+ Monotonicity)', 'mass (+1), speed (+1), grade (+1),\ncadence (0), climb_rate (+1)', fc='white', ec=MOSS_GREEN, fontsize_t=8.2, fontsize_b=7.2)
    draw_box(ax, 0.06, 0.38, 0.38, 0.16, '3 Quantile Tree Bundles (605.5 KB)', 'Pure-Dart Traversal + SHA-256 Check\nd00dfa74... (Fallback: ACSM/Minetti)', fc=SOFT_GREEN, ec=MOSS_GREEN, fontsize_t=8.2, fontsize_b=7.2)
    draw_box(ax, 0.06, 0.15, 0.38, 0.16, 'CalorieQuantileResult (P10 <= P50 <= P90)', 'Honest UI Interval e.g. "380-440 kcal (est.)"\nEmpirical 83.35% Coverage | 0.764 MAE', fc='white', ec=MOSS_GREEN, fontsize_t=8.2, fontsize_b=7.2)
    draw_arrow(ax, 0.25, 0.61, 0.25, 0.54, color=MOSS_GREEN)
    draw_arrow(ax, 0.25, 0.38, 0.25, 0.31, color=MOSS_GREEN)

    # Right: TacticalGuardianNet
    ax.add_patch(patches.Rectangle((0.51, 0.10), 0.46, 0.77, facecolor='#EEF3FA', edgecolor=STEEL_BLUE, lw=1.5))
    ax.text(0.74, 0.82, 'B. TacticalGuardianNet (72,710 Params, RTX 5070)', ha='center', fontsize=9.5, fontweight='bold', color=DARK_NAVY)
    draw_box(ax, 0.54, 0.61, 0.40, 0.15, '8 Normalized Inputs (SHA-256: 02a828d0)', 'speed_mps, grade_pct, fatigue, heading_rate,\nexperience, cadence, altitude_m, density', fc='white', ec=STEEL_BLUE, fontsize_t=8.1, fontsize_b=7.1)
    draw_box(ax, 0.54, 0.38, 0.40, 0.16, 'Encoder + Residual Highway Block', '2x Linear(128)+LayerNorm+LeakyReLU(0.1)\nh_out = h + Res(LayerNorm, LeakyReLU)', fc=SOFT_BLUE, ec=STEEL_BLUE, fontsize_t=8.1, fontsize_b=7.1)
    draw_box(ax, 0.54, 0.15, 0.125, 0.16, 'Incursion\nHead', 'sprint_mps\nduration_s', fc='white', ec=STEEL_BLUE, fontsize_t=7.8, fontsize_b=7.0)
    draw_box(ax, 0.68, 0.15, 0.12, 0.16, 'Crate\nHead', 'detour_m', fc='white', ec=STEEL_BLUE, fontsize_t=7.8, fontsize_b=7.0)
    draw_box(ax, 0.815, 0.15, 0.125, 0.16, 'Guardian\nHead', 'P10 / P50\nP90 mult', fc='white', ec=STEEL_BLUE, fontsize_t=7.8, fontsize_b=7.0)
    draw_arrow(ax, 0.74, 0.61, 0.74, 0.54, color=DARK_NAVY)
    draw_arrow(ax, 0.64, 0.38, 0.60, 0.31, color=DARK_NAVY)
    draw_arrow(ax, 0.74, 0.38, 0.74, 0.31, color=DARK_NAVY)
    draw_arrow(ax, 0.84, 0.38, 0.88, 0.31, color=DARK_NAVY)

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_5_3_ml_architecture.png', dpi=240, bbox_inches='tight')
    plt.close()

# ------------------------------------------------------------------
# FIGURE 6.8: Calorie Surrogate Stratified Benchmark Plot (Headroom fixed!)
# ------------------------------------------------------------------
def make_fig_6_calorie():
    meta = json.load(open('assets/models/calorie_meta.json'))
    strata = [s for s in meta['stratification'] if s['category'] in ('Speed Band', 'Grade Band')]
    labels = [s['stratum'].replace(' (', '\n(') for s in strata]
    surr = [s['surrogate_mae'] for s in strata]
    leg = [s['legacy_mae'] for s in strata]

    x = np.arange(len(labels))
    w = 0.36
    fig, ax = plt.subplots(figsize=(10.5, 4.8), dpi=240)
    b1 = ax.bar(x - w/2, leg, w, label='Legacy Flat Baseline (Overall MAE = 3.518 kcal/min)', color='#D97757', edgecolor='#833C0C')
    b2 = ax.bar(x + w/2, surr, w, label='LightGBM Quantile Surrogate P50 (Overall MAE = 0.764 kcal/min)', color='#46663A', edgecolor='#1E3517')

    ax.set_ylabel('Mean Absolute Error (kcal/min)', fontsize=10, fontweight='bold')
    ax.set_title('Stratified Energy Expenditure Error: LightGBM P50 Surrogate vs. Flat Factor Baseline', fontsize=11, fontweight='bold', color=DARK_NAVY)
    ax.set_xticks(x)
    ax.set_xticklabels(labels, fontsize=7.6, rotation=18, ha='right')
    ax.set_ylim(0, 7.6)
    ax.grid(axis='y', linestyle='--', alpha=0.45)
    ax.legend(fontsize=8.5, frameon=True, loc='upper right')

    for rect in b1:
        h = rect.get_height()
        if h > 0:
            ax.text(rect.get_x() + rect.get_width()/2, h + 0.10, f'{h:.2f}', ha='center', va='bottom', fontsize=7.0)
    for rect in b2:
        h = rect.get_height()
        ax.text(rect.get_x() + rect.get_width()/2, h + 0.10, f'{h:.2f}', ha='center', va='bottom', fontsize=7.0, fontweight='bold', color='#1E3517')

    ax.annotate('Overall P50 MAE reduction: 78.3%\nEmpirical [P10, P90] coverage: 83.35% (Target >= 80%)',
                xy=(0.015, 0.84), xycoords='axes fraction', fontsize=8.3,
                bbox=dict(boxstyle='round,pad=0.35', facecolor=SOFT_GREEN, edgecolor=MOSS_GREEN))

    plt.tight_layout()
    plt.savefig('report_output/figures/fig_6_8_calorie_benchmarks.png', dpi=240, bbox_inches='tight')
    plt.close()

if __name__ == '__main__':
    make_fig_1_1()
    make_fig_4_1()
    make_fig_5_1()
    make_fig_5_2()
    make_fig_5_3()
    make_fig_6_calorie()
    print('Updated figures successfully:', sorted(os.listdir('report_output/figures')))
