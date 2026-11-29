import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/team_validation.dart';
import '../../../models/crew.dart';
import '../../../models/season.dart';
import '../../../services/crew_season_service.dart';
import '../../../ui/ui.dart';

/// Season standings and crew weekly goals view.
class SeasonCrewView extends StatefulWidget {
  final CrewSeasonService? service;

  const SeasonCrewView({super.key, this.service});

  @override
  State<SeasonCrewView> createState() => _SeasonCrewViewState();
}

class _SeasonCrewViewState extends State<SeasonCrewView> {
  late final CrewSeasonService _service;
  Timer? _countdownTicker;
  final ValueNotifier<int> _remainingSecondsNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? CrewSeasonService.instance;
    _initData();
  }

  Future<void> _initData() async {
    await _service.loadCachedData();
    _updateCountdownFromService();
    _startCountdownTimer();
    await _service.refresh();
    if (mounted) {
      _updateCountdownFromService();
    }
  }

  void _updateCountdownFromService() {
    if (!mounted) return;
    final season = _service.currentSeason.value;
    if (season != null) {
      final now = DateTime.now().toUtc();
      final diff = season.season.endsAt.difference(now).inSeconds;
      _remainingSecondsNotifier.value = diff > 0 ? diff : 0;
    }
  }

  void _startCountdownTimer() {
    _countdownTicker?.cancel();
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSecondsNotifier.value > 0) {
        _remainingSecondsNotifier.value--;
      }
    });
  }

  @override
  void dispose() {
    _countdownTicker?.cancel();
    _remainingSecondsNotifier.dispose();
    super.dispose();
  }

  String _formatCountdown(int seconds) {
    if (seconds <= 0) return 'Season completed';
    final days = seconds ~/ 86400;
    final hours = (seconds % 86400) ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (days > 0) {
      return '${days}d ${hours}h ${minutes}m left';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m ${secs}s left';
    } else {
      return '${minutes}m ${secs}s left';
    }
  }

  String _formatLocalDate(DateTime utcDate) {
    final local = utcDate.toLocal();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = months[local.month - 1];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    final minutePadded = local.minute.toString().padLeft(2, '0');
    return '$m ${local.day}, $hour12:$minutePadded $amPm';
  }

  void _showCreateCrewDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _CreateCrewDialog(
        onCreate: (name) async {
          Navigator.pop(ctx);
                    try {
            await _service.createCrew(name);
            AppToast.showGlobal(
              'Crew created successfully! Invite runners with your code.',
              type: AppToastType.success,
            );
          } catch (e) {
            AppToast.showGlobal(
              'Could not create crew: ',
              type: AppToastType.error,
            );
          } finally {
                      }
        },
      ),
    );
  }

  void _showJoinCrewDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _JoinCrewDialog(
        onJoin: (code) async {
          Navigator.pop(ctx);
                    try {
            await _service.joinCrew(code);
            AppToast.showGlobal(
              'Joined crew successfully!',
              type: AppToastType.success,
            );
          } catch (e) {
            AppToast.showGlobal(
              'Could not join crew: ',
              type: AppToastType.error,
            );
          } finally {
                      }
        },
      ),
    );
  }

  void _showSetGoalDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _SetGoalDialog(
        onSave: (type, target) async {
          Navigator.pop(ctx);
                    try {
            await _service.setCrewGoal(type, target);
            AppToast.showGlobal(
              'Weekly goal updated!',
              type: AppToastType.success,
            );
          } catch (e) {
            AppToast.showGlobal(
              'Could not set goal: ',
              type: AppToastType.error,
            );
          } finally {
                      }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _service.isOffline,
      builder: (context, offline, _) {
        return ValueListenableBuilder<CurrentSeasonData?>(
          valueListenable: _service.currentSeason,
          builder: (context, seasonData, _) {
            return ValueListenableBuilder<MyCrewData?>(
              valueListenable: _service.currentCrew,
              builder: (context, crewData, _) {
                return RefreshIndicator(
                  onRefresh: () async {
                    await _service.refresh();
                    if (mounted) _updateCountdownFromService();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (offline) ...[
                          _buildOfflineBanner(),
                          const SizedBox(height: AppSpacing.s16),
                        ],
                        _buildSeasonSection(seasonData),
                        const SizedBox(height: AppSpacing.s24),
                        _buildCrewSection(crewData),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: AppSpacing.br12,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 16, color: AppColors.rival),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              'Offline • Showing cached season and crew standings',
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeasonSection(CurrentSeasonData? seasonData) {
    final season = seasonData?.season;
    final standing = seasonData?.userStanding;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br20,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'ACTIVE SEASON',
                  style: AppText.label.copyWith(
                    color: AppColors.accent,
                    letterSpacing: 1.0,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: AppSpacing.brFull,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    ValueListenableBuilder<int>(
                      valueListenable: _remainingSecondsNotifier,
                      builder: (context, remaining, _) {
                        return Text(
                          _formatCountdown(remaining),
                          style: AppText.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            season?.name ?? 'Monthly Season',
            style: AppText.headingSmall.copyWith(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (season != null) ...[
            const SizedBox(height: 4),
            Text(
              'Ends ${_formatLocalDate(season.endsAt)} (Local time)',
              style: AppText.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          // Runner standing card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppSpacing.br12,
              border: Border.all(color: AppColors.border),
            ),
            child: standing != null
                ? Row(
                    children: [
                      Expanded(
                        child: _buildStatCol(
                          'Rank',
                          standing.seasonRank > 0
                              ? '#${standing.seasonRank}'
                              : '-',
                        ),
                      ),
                      Expanded(
                        child: _buildStatCol(
                          'Area',
                          '${standing.totalAreaSqm.toStringAsFixed(0)} m²',
                        ),
                      ),
                      Expanded(
                        child: _buildStatCol(
                          'Distance',
                          '${(standing.totalDistanceM / 1000).toStringAsFixed(1)} km',
                        ),
                      ),
                      Expanded(child: _buildStatCol('XP', '${standing.xp}')),
                    ],
                  )
                : Text(
                    'No season activity recorded yet. Run and capture territory this month to claim your standing.',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
          ),
          if (seasonData != null && seasonData.factionStandings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s16),
            Text(
              'Faction Standings',
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            ...seasonData.factionStandings.map((f) => _buildFactionRow(f)),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCol(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: AppText.bodyLarge.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppText.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildFactionRow(SeasonFactionStanding faction) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              faction.faction,
              style: AppText.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            flex: 4,
            child: Text(
              '${faction.runnerCount} runners • ${faction.totalAreaSqm.toStringAsFixed(0)} m²',
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCrewSection(MyCrewData? crewData) {
    final crew = crewData?.crew;

    if (crew == null) {
      return _buildNoCrewCard();
    }

    final isLeader = crewData?.isLeader ?? false;
    final goal = crewData?.activeGoal;
    final members = crewData?.members ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br20,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'YOUR CREW',
                  style: AppText.label.copyWith(
                    color: AppColors.accent,
                    letterSpacing: 1.0,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Semantics(
                button: true,
                label: 'Copy crew join code ${crew.joinCode}',
                child: InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: crew.joinCode));
                    AppToast.showGlobal(
                      'Join code ${crew.joinCode} copied to clipboard',
                      type: AppToastType.info,
                    );
                  },
                  borderRadius: AppSpacing.brFull,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: AppSpacing.brFull,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          crew.joinCode,
                          style: AppText.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.copy_rounded,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            crew.name,
            style: AppText.headingSmall.copyWith(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.s20),

          // Weekly goal card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppSpacing.br16,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s4,
                  children: [
                    Text(
                      'WEEKLY CREW GOAL',
                      style: AppText.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isLeader)
                      SecondaryButton(
                        label: goal != null ? 'Edit Target' : 'Set Target',
                        onPressed: _showSetGoalDialog,
                        isFullWidth: false,
                        height: 38,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                if (goal != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          goal.goalType == 'distance'
                              ? '${(goal.currentValue / 1000).toStringAsFixed(1)} / ${(goal.targetValue / 1000).toStringAsFixed(1)} km'
                              : '${goal.currentValue.toStringAsFixed(0)} / ${goal.targetValue.toStringAsFixed(0)} m²',
                          style: AppText.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        '${goal.progressPercent.toStringAsFixed(0)}%',
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  ClipRRect(
                    borderRadius: AppSpacing.brFull,
                    child: LinearProgressIndicator(
                      value: (goal.progressPercent / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.surface,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accent,
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    isLeader
                        ? 'Set a weekly distance or area target for your crew.'
                        : 'No weekly goal active yet. Ask your crew leader to set one.',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s20),

          // Member roster
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Members (${members.length}/10)',
                  style: AppText.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Flexible(
                child: Text(
                  'Weekly contribution',
                  style: AppText.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          ...members.map((m) => _buildMemberRow(m)),
        ],
      ),
    );
  }

  Widget _buildMemberRow(CrewMember member) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: member.isLeader
                ? AppColors.accent.withValues(alpha: 0.2)
                : AppColors.surface2,
            child: Icon(
              member.isLeader ? Icons.star_rounded : Icons.person_outline,
              size: 15,
              color: member.isLeader ? AppColors.accent : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    member.username,
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (member.isLeader) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: AppSpacing.brFull,
                    ),
                    child: Text(
                      'Leader',
                      style: AppText.caption.copyWith(
                        color: AppColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            flex: 2,
            child: Text(
              '${(member.weeklyDistanceM / 1000).toStringAsFixed(1)} km • ${member.weeklyAreaSqm.toStringAsFixed(0)} m²',
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoCrewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br20,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.group_work_outlined,
              size: 28,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'Crew Weekly Goals',
            style: AppText.headingSmall.copyWith(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Join or create a crew to tackle weekly distance and area goals together. Each runner can belong to one crew of up to 10 members.',
            textAlign: TextAlign.center,
            style: AppText.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.s20),
          PrimaryButton(label: 'Create Crew', onPressed: _showCreateCrewDialog),
          const SizedBox(height: AppSpacing.s12),
          SecondaryButton(
            label: 'Join with Code',
            onPressed: _showJoinCrewDialog,
          ),
        ],
      ),
    );
  }
}

class _CreateCrewDialog extends StatefulWidget {
  final Future<void> Function(String name) onCreate;
  const _CreateCrewDialog({required this.onCreate});

  @override
  State<_CreateCrewDialog> createState() => _CreateCrewDialogState();
}

class _CreateCrewDialogState extends State<_CreateCrewDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _validationError;
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.br20,
        side: const BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          const Icon(
            Icons.group_add_rounded,
            color: AppColors.accent,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              'Create Runner Crew',
              style: AppText.titleSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Form a squad of up to 10 runners to pool weekly territory gains and take on cooperative challenges.',
            style: AppText.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          TextField(
            controller: _controller,
            autofocus: true,
            style: AppText.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLength: 24,
            onChanged: (val) {
              setState(() {
                _validationError = TeamNameValidator.validate(val);
              });
            },
            decoration: InputDecoration(
              labelText: 'Crew name',
              hintText: 'e.g. Apex Sprinters',
              labelStyle: const TextStyle(color: AppColors.textMuted),
              errorText: _validationError,
              filled: true,
              fillColor: AppColors.surface2,
              border: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(
                  color: AppColors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: 'Cancel',
          isFullWidth: false,
          onPressed: () => Navigator.pop(context),
        ),
        PrimaryButton(
          label: 'Create',
          isFullWidth: false,
          isLoading: _isLoading,
          onPressed: () async {
            final error = TeamNameValidator.validate(_controller.text);
            if (error != null) {
              setState(() => _validationError = error);
              return;
            }
            setState(() => _isLoading = true);
            await widget.onCreate(_controller.text.trim());
          },
        ),
      ],
    );
  }
}

class _JoinCrewDialog extends StatefulWidget {
  final Future<void> Function(String code) onJoin;
  const _JoinCrewDialog({required this.onJoin});

  @override
  State<_JoinCrewDialog> createState() => _JoinCrewDialogState();
}

class _JoinCrewDialogState extends State<_JoinCrewDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.br20,
        side: const BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          const Icon(
            Icons.group_work_rounded,
            color: AppColors.accent,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              'Join Runner Crew',
              style: AppText.titleSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter the 8-character invite code provided by your crew captain.',
            style: AppText.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          TextField(
            controller: _controller,
            autofocus: true,
            style: AppText.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Crew join code',
              hintText: 'e.g. CRW-9X8Y',
              labelStyle: const TextStyle(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.surface2,
              border: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(
                  color: AppColors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: 'Cancel',
          isFullWidth: false,
          onPressed: () => Navigator.pop(context),
        ),
        PrimaryButton(
          label: 'Join Crew',
          isFullWidth: false,
          isLoading: _isLoading,
          onPressed: () async {
            final code = _controller.text.trim().toUpperCase();
            if (code.isEmpty) return;
            setState(() => _isLoading = true);
            await widget.onJoin(code);
          },
        ),
      ],
    );
  }
}

class _SetGoalDialog extends StatefulWidget {
  final Future<void> Function(String type, double target) onSave;
  const _SetGoalDialog({required this.onSave});

  @override
  State<_SetGoalDialog> createState() => _SetGoalDialogState();
}

class _SetGoalDialogState extends State<_SetGoalDialog> {
  final TextEditingController _controller = TextEditingController(text: '50');
  String _selectedType = 'distance';
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.br20,
        side: const BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          const Icon(
            Icons.track_changes_rounded,
            color: AppColors.accent,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              'Weekly Crew Goal',
              style: AppText.titleSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set a collective target for this week. Every member run contributes to this goal automatically.',
            style: AppText.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Distance (km)'),
                  selected: _selectedType == 'distance',
                  selectedColor: AppColors.accent.withAlpha(50),
                  labelStyle: TextStyle(
                    color: _selectedType == 'distance'
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _selectedType = 'distance';
                        _controller.text = '50';
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Area (m²)'),
                  selected: _selectedType == 'area',
                  selectedColor: AppColors.accent.withAlpha(50),
                  labelStyle: TextStyle(
                    color: _selectedType == 'area'
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _selectedType = 'area';
                        _controller.text = '5000';
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            style: AppText.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              labelText: _selectedType == 'distance'
                  ? 'Target Distance (km)'
                  : 'Target Area (m²)',
              labelStyle: const TextStyle(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.surface2,
              border: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppSpacing.br12,
                borderSide: const BorderSide(
                  color: AppColors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: 'Cancel',
          isFullWidth: false,
          onPressed: () => Navigator.pop(context),
        ),
        PrimaryButton(
          label: 'Save Goal',
          isFullWidth: false,
          isLoading: _isLoading,
          onPressed: () async {
            final val = double.tryParse(_controller.text.trim());
            if (val == null || val <= 0) return;
            final target = _selectedType == 'distance' ? val * 1000.0 : val;
            setState(() => _isLoading = true);
            await widget.onSave(_selectedType, target);
          },
        ),
      ],
    );
  }
}
