import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../services/run_postcard_service.dart';
import '../../../ui/ui.dart';

/// Drop and browse personal geo-tagged Run Postcards (local map diary).
class RunPostcardSheet extends StatefulWidget {
  final LatLng currentLocation;
  final String? runId;

  const RunPostcardSheet({
    super.key,
    required this.currentLocation,
    this.runId,
  });

  static Future<void> show(
    BuildContext context, {
    required LatLng currentLocation,
    String? runId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          RunPostcardSheet(currentLocation: currentLocation, runId: runId),
    );
  }

  @override
  State<RunPostcardSheet> createState() => _RunPostcardSheetState();
}

class _RunPostcardSheetState extends State<RunPostcardSheet> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedMood = 'Strong';
  static const _moods = ['Strong', 'Scenic', 'Fast', 'Tough'];

  @override
  void initState() {
    super.initState();
    RunPostcardService().initialize();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _savePostcard() async {
    await RunPostcardService().addPostcard(
      location: widget.currentLocation,
      note: _noteController.text,
      mood: _selectedMood,
      runId: widget.runId,
    );
    _noteController.clear();
    if (!mounted) return;
    AppToast.show(
      context,
      'Run postcard pinned to map',
      type: AppToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s20,
        AppSpacing.s16,
        AppSpacing.s20,
        MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.paddingOf(context).bottom +
            AppSpacing.s20,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: AppSpacing.r24),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'Run Postcards',
              style: AppText.headingSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Leave a personal note at this coordinate for your map diary.',
              style: AppText.caption.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s14),
            Wrap(
              spacing: AppSpacing.s8,
              children: _moods.map((m) {
                final selected = m == _selectedMood;
                return ChoiceChip(
                  label: Text(m),
                  selected: selected,
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surface2,
                  labelStyle: AppText.labelMedium.copyWith(
                    color: selected
                        ? AppColors.onAccent
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedMood = m),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.s12),
            TextField(
              controller: _noteController,
              maxLength: 120,
              style: AppText.bodyMedium.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Sunrise over the north loop...',
                hintStyle: AppText.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.surface2,
                border: OutlineInputBorder(
                  borderRadius: AppRadius.br12,
                  borderSide: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            PrimaryButton(
              label: 'Pin postcard here',
              icon: Icons.add_location_alt_rounded,
              onPressed: _savePostcard,
            ),
            const SizedBox(height: AppSpacing.s16),
            ValueListenableBuilder<List<RunPostcard>>(
              valueListenable: RunPostcardService().postcardsNotifier,
              builder: (context, items, _) {
                if (items.isEmpty) {
                  return Text(
                    'No postcards pinned yet.',
                    style: AppText.caption.copyWith(color: AppColors.textMuted),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent postcards (${items.length})',
                      style: AppText.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    ...items
                        .take(4)
                        .map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.s8,
                            ),
                            child: AppCard(
                              padding: const EdgeInsets.all(AppSpacing.s12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.note,
                                          style: AppText.bodyMedium.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${p.mood} • ${p.location.latitude.toStringAsFixed(4)}, ${p.location.longitude.toStringAsFixed(4)}',
                                          style: AppText.micro.copyWith(
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                    onPressed: () => RunPostcardService()
                                        .deletePostcard(p.id),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
