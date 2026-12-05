import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../models/friend.dart';
import '../../../services/streak_freeze_service.dart';
import '../../../ui/ui.dart';

export 'social_add_friend_dialog.dart';

/// Squad tab displaying active friends and incoming squad invitations.
class SocialSquadTab extends StatelessWidget {
  final List<FriendUser> friends;
  final List<FriendRequestDetail> requests;
  final VoidCallback onAddFriend;
  final Future<void> Function(String reqId, String action) onRespondRequest;
  final void Function(FriendUser friend) onChallengeDuel;
  final Future<void> Function(FriendUser friend)? onRemoveFriend;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final String? myCallsign;
  final String? myRunnerId;

  const SocialSquadTab({
    super.key,
    required this.friends,
    required this.requests,
    required this.onAddFriend,
    required this.onRespondRequest,
    required this.onChallengeDuel,
    this.onRemoveFriend,
    this.shrinkWrap = false,
    this.physics,
    this.myCallsign,
    this.myRunnerId,
  });

  @override
  Widget build(BuildContext context) {
    final incomingRequests = requests
        .where((r) => r.isIncoming && r.status == 'pending')
        .toList();

    return ListView(
      shrinkWrap: shrinkWrap,
      physics:
          physics ??
          const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        0,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      children: [
        // Action row: Add friend
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Athletic squad',
              style: AppText.labelSmall.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            SecondaryButton(
              label: 'Add Friend',
              icon: Icons.person_add_rounded,
              isFullWidth: false,
              height: 38,
              onPressed: onAddFriend,
            ),
          ],
        ),

        // Runner Identity sharing card (Unique Runner ID + Name)
        if ((myRunnerId != null && myRunnerId!.isNotEmpty) ||
            (myCallsign != null && myCallsign!.isNotEmpty)) ...[
          const SizedBox(height: AppSpacing.s10),
          _buildIdentityShareCard(),
        ],

        const SizedBox(height: AppSpacing.s12),

        // Incoming requests
        if (incomingRequests.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppSpacing.br16,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.mark_email_unread_rounded,
                      color: AppColors.accent,
                      size: 16,
                    ),
                    const SizedBox(width: AppSpacing.s6),
                    Text(
                      'Incoming squad invitations (${incomingRequests.length})',
                      style: AppText.labelMedium.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                ...incomingRequests.map((r) => _buildRequestCard(r)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],

        // Friends list
        if (friends.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.s24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.br16,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.group_off_rounded,
                  color: AppColors.textMuted,
                  size: 40,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'No squad members yet',
                  style: AppText.titleSmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.s6),
                Text(
                  'Add rival athletes or team members to monitor their territories and challenge them to duels.',
                  textAlign: TextAlign.center,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                PrimaryButton(
                  label: 'Add Friend',
                  icon: Icons.person_add_rounded,
                  onPressed: onAddFriend,
                ),
              ],
            ),
          )
        else
          ...friends.map((f) => _buildFriendCard(f)),
      ],
    );
  }

  Widget _buildIdentityShareCard() {
    final hasId = myRunnerId != null && myRunnerId!.isNotEmpty;
    final hasName = myCallsign != null && myCallsign!.isNotEmpty;
    final primaryValue = hasId ? myRunnerId! : myCallsign!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: AppSpacing.br12,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.badge_outlined,
              color: AppColors.accent,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasId ? 'Runner ID: $myRunnerId' : 'Name: $myCallsign',
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (hasId && hasName) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Name: $myCallsign',
                    style: AppText.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: primaryValue));
              AppToast.showGlobal(
                'Copied "$primaryValue"! Friends can add you by ID or Name.',
                type: AppToastType.info,
              );
            },
            borderRadius: AppSpacing.brFull,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppSpacing.brFull,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.copy_rounded,
                    size: 13,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Copy',
                    style: AppText.caption.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s6),
          InkWell(
            onTap: () async {
              final inviteText = hasId && hasName
                  ? 'Add me on Territory Runner! Name: $myCallsign | Runner ID: $myRunnerId'
                  : 'Add me on Territory Runner: $primaryValue';
              try {
                await SharePlus.instance.share(ShareParams(text: inviteText));
              } catch (e) {
                AppLogger.debug(
                  'System share sheet note ($e), falling back to clipboard copy',
                  tag: 'SocialSquadTab',
                );
                await Clipboard.setData(ClipboardData(text: inviteText));
                AppToast.showGlobal(
                  'Invite copied to clipboard!',
                  type: AppToastType.info,
                );
              }
            },
            borderRadius: AppSpacing.brFull,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.share_rounded,
                size: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(FriendRequestDetail req) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s8),
      padding: const EdgeInsets.all(AppSpacing.s10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br12,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.surface2,
            child: Text(
              req.requesterName.isNotEmpty
                  ? req.requesterName[0].toUpperCase()
                  : 'R',
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req.requesterName,
                  style: AppText.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  req.requesterCode.isNotEmpty
                      ? '${req.requesterCode}${req.requesterFaction.isNotEmpty ? ' • ${req.requesterFaction}' : ''}'
                      : req.requesterFaction,
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.check_circle_rounded,
              color: AppColors.accent,
              size: 28,
            ),
            tooltip: 'Accept',
            onPressed: () => onRespondRequest(req.id, 'accept'),
          ),
          IconButton(
            icon: const Icon(
              Icons.cancel_rounded,
              color: AppColors.error,
              size: 28,
            ),
            tooltip: 'Decline',
            onPressed: () => onRespondRequest(req.id, 'decline'),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendCard(FriendUser friend) {
    final areaFormatted = friend.totalAreaSqm >= 1e6
        ? '${(friend.totalAreaSqm / 1e6).toStringAsFixed(2)} km²'
        : '${friend.totalAreaSqm.toStringAsFixed(0)} m²';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s10),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br16,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.surface2,
            child: Text(
              friend.username.isNotEmpty
                  ? friend.username[0].toUpperCase()
                  : 'R',
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        friend.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.titleSmall.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: AppSpacing.brFull,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        'Lvl ${friend.level}',
                        style: AppText.micro.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  '${friend.runnerCode.isNotEmpty ? '${friend.runnerCode} • ' : ''}'
                  '${friend.faction.isNotEmpty ? '${friend.faction} • ' : ''}'
                  '$areaFormatted • ${friend.totalRuns} runs',
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Builder(
            builder: (ctx) => IconButton(
              tooltip: 'Squad rescue nudge (+15 XP)',
              icon: const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.gold,
                size: 20,
              ),
              onPressed: () async {
                final awarded = await StreakFreezeService().recordSquadNudge(
                  friend.id,
                );
                if (!ctx.mounted) return;
                AppToast.show(
                  ctx,
                  awarded
                      ? 'Sent streak nudge to ${friend.username}! +15 XP'
                      : 'Already nudged ${friend.username} today.',
                  type: awarded ? AppToastType.success : AppToastType.info,
                );
              },
            ),
          ),
          SecondaryButton(
            label: 'Duel',
            icon: Icons.sports_kabaddi_rounded,
            isFullWidth: false,
            height: 48,
            onPressed: () => onChallengeDuel(friend),
          ),
          if (onRemoveFriend != null) ...[
            const SizedBox(width: AppSpacing.s6),
            IconButton(
              tooltip: 'Remove friend',
              icon: const Icon(
                Icons.person_remove_outlined,
                color: AppColors.textMuted,
                size: 20,
              ),
              onPressed: () => onRemoveFriend!(friend),
            ),
          ],
        ],
      ),
    );
  }
}
