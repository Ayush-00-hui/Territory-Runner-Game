import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/run_bingo_service.dart';
import '../../../ui/ui.dart';

/// Weekly 3x3 Run Bingo habit board with tap-to-mark tiles and Bingo celebration pill.
class RunBingoCard extends StatefulWidget {
  const RunBingoCard({super.key});

  @override
  State<RunBingoCard> createState() => _RunBingoCardState();
}

class _RunBingoCardState extends State<RunBingoCard> {
  final RunBingoService _service = RunBingoService();

  @override
  void initState() {
    super.initState();
    _service.init();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ValueListenableBuilder<List<bool>>(
      valueListenable: _service.completedNotifier,
      builder: (context, completed, _) {
        final count = completed.where((v) => v).length;
        final hasBingo = _service.hasBingo;

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.s14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.grid_view_rounded,
                    size: 16,
                    color: hasBingo ? palette.gold : palette.accent,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      'Weekly run bingo',
                      style: AppText.labelMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: AppSpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: hasBingo
                          ? palette.gold.withValues(alpha: 0.16)
                          : palette.surface2,
                      borderRadius: AppRadius.brFull,
                      border: Border.all(
                        color: hasBingo
                            ? palette.gold.withValues(alpha: 0.55)
                            : palette.border,
                      ),
                    ),
                    child: Text(
                      hasBingo ? 'Bingo! +100 XP' : '$count / 9 done',
                      style: AppText.micro.copyWith(
                        color: hasBingo ? palette.gold : palette.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s10),
              Column(
                children: List.generate(3, (row) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: row < 2 ? 6 : 0),
                    child: Row(
                      children: List.generate(3, (col) {
                        final idx = row * 3 + col;
                        final done = completed[idx];
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: col < 2 ? 6 : 0),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _service.toggleTile(idx);
                              },
                              child: AnimatedContainer(
                                duration: AppMotion.duration(
                                  context,
                                  AppMotion.fast,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: done
                                      ? palette.accent.withValues(alpha: 0.16)
                                      : palette.surface2,
                                  borderRadius: AppRadius.br12,
                                  border: Border.all(
                                    color: done
                                        ? palette.accent.withValues(alpha: 0.55)
                                        : palette.border,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (done) ...[
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 12,
                                          color: palette.accent,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        RunBingoService.tiles[idx],
                                        style: AppText.micro.copyWith(
                                          color: done
                                              ? palette.accent
                                              : palette.textSecondary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
