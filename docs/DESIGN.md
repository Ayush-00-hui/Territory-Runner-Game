# Territory Runner Design System: Calm Athletic Utility

## 1. Core Philosophy & Principles

Territory Runner is an outdoor performance tool and territory game designed for runners under bright sunlight, fatigued movement, and single-handed interaction.

1. **Calm, Minimal, Premium**: Zero shouting, zero synthetic hype, zero red shame badges.
2. **One Accent Only**: Moss (`#A3C586` dark mode, `#46663A` light mode) provides focused visual emphasis. No rainbow gradients or competing chromatic accents.
3. **Zero Glow Policy**: Strictly zero colored shadows or blurred colored fills (`BoxShadow(color: accent, blurRadius: >0)` is strictly forbidden and enforced by CI/lint tests). All elevation is neutral charcoal/black (`AppElevation.floating` or neutral borders).
4. **Authoritative Typography**: Inter sans-serif across all UI. Tabular figures (`FontFeature.tabularFigures()`) on all dynamic metrics, paces, times, and coordinates to prevent visual jitter. Hardcoded font sizes outside theme are strictly forbidden and guarded by unit tests.
5. **48 dp Minimum Touch Targets**: Every button, chip, toggle, tab, and hit zone enforces a minimum interactive bounding box of 48×48 dp (`kMinInteractiveDimension`) for reliable one-handed operation during runs.
6. **Accessibility & Semantics**: Full semantic labeling on interactive controls, toggles, and countdown timers. Decorative graphics marked with `excludeFromSemantics: true`.
7. **Reduced Motion**: Respects `MediaQuery.disableAnimations` and `AppMotion.shouldReduceMotion(context)`. Looping timers are eliminated; transitions swap instantly to zero duration.
8. **Text Scale Resilience**: Dynamic UI layout survives `textScaler: TextScaler.linear(2.0)` without render overflows.

---

## 2. Design Tokens Reference

### Typography (`lib/ui/theme/app_text.dart`)

| Token | Size (sp) | Weight | Line Height | Usage |
| :--- | :--- | :--- | :--- | :--- |
| `displayHero` | 64 | w700 | Tabular | Ambient AMOLED full-screen readouts |
| `displayLarge` | 44 | w700 | Tabular | Primary live pace & distance hero digits |
| `displayMedium` | 36 | w700 | Tabular | Secondary metric hero readouts |
| `displaySmall` | 28 | w700 | Tabular | Split stats & summary metric cards |
| `titleLarge` | 22 | w600 | 1.25 | Screen headers, modal sheet titles |
| `titleMedium` | 18 | w600 | 1.30 | Card titles, section headers |
| `titleSmall` | 15 | w600 | 1.35 | Sub-section headers, list tile titles |
| `bodyLarge` | 15 | w400 | 1.45 | Extended editorial copy, coach briefings |
| `bodyMedium` | 13 | w400 | 1.40 | Primary body text, descriptions |
| `bodySmall` | 11 | w400 | 1.35 | Helper text, secondary descriptions |
| `statMedium` | 20 | w600 | Tabular | Grid metric values |
| `statSmall` | 13 | w600 | Tabular | Compact tabular metrics, leaderboard stats |
| `statUnit` | 13 | w600 | Tabular | Metric units (`km`, `/km`, `m²`) |
| `labelLarge` | 13 | w600 | 1.20 | Primary button labels |
| `labelMedium` | 11 | w600 | 1.20 | Secondary chips, segment controls |
| `labelSmall` | 10 | w600 | 1.20 | Overline categories (tracking: +0.8) |
| `caption` | 11 | w400 | 1.20 | Metadata, timestamps, footnote copy |
| `badge` | 10 | w600 | 1.00 | Micro status indicators ('Active', 'You') |

### Spacing & Radii (`lib/ui/theme/app_spacing.dart`)

- **4-pt Grid**: `s4` (4), `s8` (8), `s10` (10), `s12` (12), `s14` (14), `s16` (16), `s20` (20), `s24` (24), `s32` (32)
- **Radii**: `br8` (8), `br12` (12), `br14` (14), `br16` (16), `br20` (20), `brFull` (999)

### Elevation & Shadows (`lib/ui/theme/app_elevation.dart`)

All glow was completely removed from the design system. Shadows are strictly neutral:
```dart
static const List<BoxShadow> floating = [
  BoxShadow(
    color: Color(0x33000000), // 20% neutral black
    blurRadius: 16,
    offset: Offset(0, 8),
  ),
];
```

---

## 3. Calm Copywriting Guidelines

1. **Sentence Case Everywhere**:
   - `Start run` (not `START RUN`)
   - `Resume run?` (not `RESUME RUN?`)
   - `Adaptive daily goals` (not `ADAPTIVE DAILY GOALS`)
   - Overlines are the only exception where tracked uppercase is permitted.
2. **Empathetic & Non-Punitive**:
   - No red "MISSED WORKOUT" or "STREAK BROKEN" shame badges.
   - Rest days and missed sessions roll over calmly without penalty.
3. **Runner-First Clarity**:
   - Use plain running terminology: `Pace`, `Cadence`, `Elevation gain`, `Territory area`.
   - Avoid bloated sci-fi jargon (e.g. use `Active team` rather than `Faction syndicate stronghold`).

---

## 4. Automated Verification & Guardrails

- `test/design_system_lint_test.dart`:
  - Scans all files in `lib/` to guarantee zero non-neutral/colored `BoxShadow` instances exist.
  - Scans all files in `lib/` to guarantee zero hardcoded `fontSize:` declarations exist outside `lib/ui/theme/`.
- `test/text_scale_overflow_test.dart`:
  - Renders Home, Map HUD, Run Summary, Profile, and History components under `textScaler: TextScaler.linear(2.0)` at standard device resolution (`390×844`) to guarantee zero overflow errors.
