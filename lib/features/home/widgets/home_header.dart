import 'package:flutter/material.dart';

import '../../../models/runner_profile.dart';
import '../../../services/api_client.dart';
import '../../../services/run_log_service.dart';
import '../../../ui/ui.dart';
import '../../social/widgets/friend_requests_inbox_sheet.dart';
import '../../social/widgets/social_add_friend_dialog.dart';

/// Executive Athlete Home Header
/// Features avatar with thin athletic level ring, greeting, callsign,
/// and the unified CombinedStatusIndicator (GPS + Sync).
/// Streak and faction are moved to Profile per H3.
class HomeHeader extends StatelessWidget {
  final RunnerProfile profile;
  final double? accuracyMeters;
  final bool isGpsSearching;

  const HomeHeader({
    super.key,
    required this.profile,
    this.accuracyMeters,
    this.isGpsSearching = false,
  });

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final callsign = profile.username.isNotEmpty ? profile.username : 'Runner';
    final int nextLevelXp = profile.level * 250;
    final double levelProgress = (profile.xp / nextLevelXp).clamp(0.05, 1.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar circle with thin athletic level progression ring (replaces Level chip)
        ProgressRing(
          progress: levelProgress,
          size: 50,
          strokeWidth: 2.5,
          progressColor: AppColors.accent,
          trackColor: AppColors.surface2,
          center: Container(
            height: 42,
            width: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
            ),
            child: Center(
              child: Text(
                callsign.isNotEmpty ? callsign[0].toUpperCase() : 'R',
                style: AppText.titleMedium.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),

        // Greeting, Callsign, and Level indicator
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _greeting(),
                style: AppText.labelSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                callsign,
                style: AppText.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'Level ${profile.level}',
                style: AppText.caption.copyWith(color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s4),
              _buildWeekStreakStrip(),
            ],
          ),
        ),

        const SizedBox(width: AppSpacing.s6),

        // Friend Requests Inbox + Add Friend (`+`) trigger
        FriendInboxActionButtons(
          compact: true,
          onOpenInbox: () => showFriendRequestsInboxSheet(
            context,
            currentCallsign: callsign,
            currentRunnerId: profile.displayRunnerId,
          ),
          onAddFriend: () => showAddFriendDialog(
            context,
            apiClient: ApiClient(),
            currentCallsign: callsign,
            currentRunnerId: profile.displayRunnerId,
            onAdded: () {},
          ),
        ),

        const SizedBox(width: AppSpacing.s6),

        // Unified calm status indicator: combines GPS and Cloud Sync (dot + label, tap for details)
        CombinedStatusIndicator(
          accuracyMeters: accuracyMeters,
          isGpsSearching: isGpsSearching,
        ),
      ],
    );
  }

  Widget _buildWeekStreakStrip() {
    final now = DateTime.now();
    // Monday = 1 .. Sunday = 7
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final runs = RunLogService().isBoxOpen
        ? RunLogService().runsNotifier.value
        : const [];
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(7, (idx) {
          final day = startOfWeek.add(Duration(days: idx));
          final hasRun = runs.any(
            (r) =>
                !r.simulated &&
                r.startedAt.year == day.year &&
                r.startedAt.month == day.month &&
                r.startedAt.day == day.day,
          );
          final isToday =
              day.year == now.year &&
              day.month == now.month &&
              day.day == now.day;

          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s4),
            child: Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasRun ? AppColors.accent : AppColors.surface2,
                border: Border.all(
                  color: isToday ? AppColors.accent : AppColors.borderSubtle,
                  width: isToday ? 1.2 : 0.8,
                ),
              ),
              child: Center(
                child: Text(
                  labels[idx],
                  style: AppText.caption.copyWith(
                    color: hasRun ? AppColors.onAccent : AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
