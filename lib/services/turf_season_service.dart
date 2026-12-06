import '../models/territory.dart';

/// One entry on the 14-day Neighborhood Top-3 Podium.
class SeasonPodiumEntry {
  final int rank;
  final String label;
  final double areaSqMeters;
  final bool isCurrentUser;

  const SeasonPodiumEntry({
    required this.rank,
    required this.label,
    required this.areaSqMeters,
    this.isCurrentUser = false,
  });
}

/// Computes 14-day Turf Season cadence and Neighborhood Top-3 Podium rankings.
class TurfSeasonService {
  static final DateTime _epoch = DateTime(2026, 1, 1);
  static const int seasonDays = 14;

  static ({int seasonNumber, int daysRemaining}) currentSeason({
    DateTime? now,
  }) {
    final dt = now ?? DateTime.now();
    final elapsedDays = dt.difference(_epoch).inDays.clamp(0, 100000);
    final seasonNum = (elapsedDays ~/ seasonDays) + 1;
    final dayInSeason = elapsedDays % seasonDays;
    final remaining = (seasonDays - dayInSeason).clamp(1, seasonDays);
    return (seasonNumber: seasonNum, daysRemaining: remaining);
  }

  /// Builds a Top-3 Podium from real [territories] grouped by ownerId.
  static List<SeasonPodiumEntry> buildNeighborhoodPodium({
    required List<Territory> territories,
    required String currentUserId,
    String currentUsername = 'You',
  }) {
    final Map<String, double> byOwner = {};
    for (final t in territories) {
      final owner = t.ownerId.isEmpty ? currentUserId : t.ownerId;
      byOwner[owner] = (byOwner[owner] ?? 0.0) + t.areaSqMeters;
    }

    final sorted = byOwner.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final List<SeasonPodiumEntry> podium = [];
    for (int i = 0; i < sorted.length && i < 3; i++) {
      final entry = sorted[i];
      final isMe =
          entry.key == currentUserId ||
          (currentUserId.isEmpty && !entry.key.contains('rival'));
      podium.add(
        SeasonPodiumEntry(
          rank: i + 1,
          label: isMe
              ? currentUsername
              : 'Runner ${entry.key.substring(0, entry.key.length.clamp(0, 6))}',
          areaSqMeters: entry.value,
          isCurrentUser: isMe,
        ),
      );
    }
    return podium;
  }
}
