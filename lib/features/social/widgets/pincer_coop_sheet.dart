import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../services/pincer_coop_service.dart';
import '../../../ui/ui.dart';

/// Co-op Claim ("Pincer") modal for pairing two runners on opposite halves of a loop.
class PincerCoopSheet extends StatefulWidget {
  final String runnerName;

  const PincerCoopSheet({super.key, required this.runnerName});

  static Future<void> show(BuildContext context, {required String runnerName}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PincerCoopSheet(runnerName: runnerName),
    );
  }

  @override
  State<PincerCoopSheet> createState() => _PincerCoopSheetState();
}

class _PincerCoopSheetState extends State<PincerCoopSheet> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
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
      child: ValueListenableBuilder<PincerSession?>(
        valueListenable: PincerCoopService().activeSessionNotifier,
        builder: (context, session, _) {
          return Column(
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
                'Co-op Pincer Claim',
                style: AppText.headingSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                'Run opposite halves of a loop with a partner; both paths stitch into one combined territory.',
                style: AppText.caption.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s16),
              if (session == null) ...[
                PrimaryButton(
                  label: 'Host Pincer session',
                  icon: Icons.group_add_rounded,
                  onPressed: () => PincerCoopService().startSession(
                    hostRunner: widget.runnerName,
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        style: AppText.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'PIN-1234',
                          hintStyle: AppText.bodyMedium.copyWith(
                            color: AppColors.textMuted,
                          ),
                          filled: true,
                          fillColor: AppColors.surface2,
                          border: OutlineInputBorder(
                            borderRadius: AppRadius.br12,
                            borderSide: BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    SizedBox(
                      width: 96,
                      child: PrimaryButton(
                        label: 'Join',
                        onPressed: () {
                          PincerCoopService().joinSession(
                            sessionCode: _codeController.text,
                            partnerRunner: widget.runnerName,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ] else ...[
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.s14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Session ${session.sessionCode}',
                        style: AppText.titleMedium.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'Host: ${session.hostRunner} • Partner: ${session.partnerRunner ?? 'Waiting...'}',
                        style: AppText.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        'Preview stitched loop area: ${TerritoryAreaLabel.formatAreaSqMeters(PincerCoopService().estimateAreaSqM(PincerCoopService().stitchPincerPaths(hostPath: const [LatLng(51.507, -0.128), LatLng(51.508, -0.127)], partnerPath: const [LatLng(51.507, -0.128), LatLng(51.506, -0.127)])))}',
                        style: AppText.micro.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SecondaryButton(
                  label: 'End Pincer session',
                  onPressed: () => PincerCoopService().clearSession(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
