# Territory Runner — Flutter Client Architecture

The mobile client is built with Flutter 3.47+ (Dart 3.13+) following a Clean, Feature-First Architecture. It is designed for offline resiliency, real-time spatial cartography, and high-contrast athletic readability.

## Directory Structure

```text
lib/
├── core/               # Cross-cutting primitives (AppLogger, formatters, path decimator)
├── features/           # Domain features structured by business capability:
│   ├── auth/           # Firebase sign-in, Google Auth, anonymous guest upgrade
│   ├── coach/          # Gemini 2.5 Flash post-run debriefs & pace prediction
│   ├── gallery/        # Design system gallery & component preview
│   ├── gameplay/       # Offline Shoelace enclosure, Clipper2 polygon math, territory state
│   ├── history/        # Run log history, elevation charts, Land Story, shareable victory cards
│   ├── home/           # Bento athletic dashboard, Daily Pulse, Elastic Weekly Goal, Rank Card
│   ├── map/            # OpenStreetMap cartography, DynamicMapHudPill, GPS Art, Postcards, Event Zones
│   ├── onboarding/     # First-run permissions primer, athletic callsign picker, faction selection
│   ├── profile/        # Runner profile, wardrobe, privacy zones, offline map tiles, settings
│   ├── routing/        # Biased closed-loop waypoint generator for target distances
│   ├── security/       # Real-time client-side kinematic anomaly detector
│   ├── social/         # Faction leaderboards, Neighbourhood Wars, Co-op Pincer, Duels, Feed
│   └── training/       # Interval workout plans, target pace alerts, audio cues
├── models/             # Domain entities, Hive TypeAdapters, and models.dart barrel export
├── services/           # Offline-first services, GNSS, Cadence DJ, Audio-Haptic Nav, Dead-Man's Switch
├── ui/                 # Swiss Monochrome design tokens, BasketballSpinner, RunningShoeProgressBar, ui.dart
└── main.dart           # App entrypoint, service container initialization, and root routing
```
