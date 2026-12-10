import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/provenance_badge.dart';
import '../../data/models/sign_language.dart';
import '../../data/models/sign_pack.dart';
import '../../data/models/unit.dart';
import '../../data/packs/pack_repository.dart';
import '../../domain/unlocking_rules.dart';
import '../../providers/progress_controller.dart';
import 'unit_detail_screen.dart';

/// Learn tab: unit path map for the selected sign language.
///
/// Units render in pack order. A unit is `Done` when completed, otherwise
/// `In progress` when unlocked per [isUnitUnlocked], otherwise `Locked`.
/// Locked units never navigate; tapping one explains the prerequisite.
class LearnCategoriesScreen extends StatefulWidget {
  final ProgressController progressController;

  /// Repository supplying the ASL/FSL packs. Defaults to
  /// [PackRepository.instance] when omitted.
  final PackRepository? packRepository;

  const LearnCategoriesScreen({
    super.key,
    required this.progressController,
    this.packRepository,
  });

  @override
  State<LearnCategoriesScreen> createState() => _LearnCategoriesScreenState();
}

class _LearnCategoriesScreenState extends State<LearnCategoriesScreen> {
  SignLanguage _language = SignLanguage.asl;

  PackRepository get _repository =>
      widget.packRepository ?? PackRepository.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final pack = _repository.packFor(_language);
        final units = pack?.units.toList() ?? <Unit>[];
        units.sort((a, b) => a.order.compareTo(b.order));
        final completedUnitIds =
            widget.progressController.state.completedUnitIds;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Learn Sign Language'),
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SegmentedButton<SignLanguage>(
                segments: const [
                  ButtonSegment(
                    value: SignLanguage.asl,
                    label: Text('ASL'),
                    icon: Icon(Icons.front_hand_rounded),
                  ),
                  ButtonSegment(
                    value: SignLanguage.fsl,
                    label: Text('FSL'),
                    icon: Icon(Icons.waving_hand_rounded),
                  ),
                ],
                selected: {_language},
                onSelectionChanged: (selection) {
                  setState(() => _language = selection.first);
                },
              ),
              if (pack != null) ...[
                const SizedBox(height: 16),
                ExperimentalPackBanner(pack: pack),
              ],
              const SizedBox(height: 20),
              if (pack == null || units.isEmpty)
                const Text(
                  'No units available for this language yet.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (final unit in units)
                  _buildUnitCard(context, unit, units, completedUnitIds, pack),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUnitCard(
    BuildContext context,
    Unit unit,
    List<Unit> units,
    Set<String> completedUnitIds,
    SignPack pack,
  ) {
    final isDone = completedUnitIds.contains(unit.id);
    final unlocked = isUnitUnlocked(
      unit.id,
      unit.prerequisiteUnitId,
      completedUnitIds,
    );
    final isLocked = !isDone && !unlocked;
    final statusLabel = isDone ? 'Done' : (unlocked ? 'In progress' : 'Locked');
    final color = unitColorForToken(unit.themeToken);
    final icon = unitIconForToken(unit.themeToken);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isLocked ? AppColors.surfaceVariant : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              isDone
                  ? AppColors.success.withValues(alpha: 0.4)
                  : AppColors.cardBorder,
          width: isDone ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            if (isLocked) {
              String? prerequisiteTitle;
              for (final candidate in units) {
                if (candidate.id == unit.prerequisiteUnitId) {
                  prerequisiteTitle = candidate.title;
                  break;
                }
              }
              final message =
                  prerequisiteTitle != null
                      ? 'Complete "$prerequisiteTitle" first to unlock "${unit.title}".'
                      : 'Complete the previous unit first to unlock "${unit.title}".';
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(message)));
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => UnitDetailScreen(
                      unit: unit,
                      progressController: widget.progressController,
                      pack: pack,
                      packRepository: _repository,
                    ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color:
                        isLocked
                            ? AppColors.textMuted.withValues(alpha: 0.12)
                            : color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    color: isLocked ? AppColors.textMuted : color,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color:
                              isLocked
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unit.subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color:
                              isLocked
                                  ? AppColors.textMuted
                                  : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildStatusBadge(statusLabel, isLocked),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String label, bool isLocked) {
    final Color background;
    final Color foreground;
    switch (label) {
      case 'Done':
        background = AppColors.successContainer;
        foreground = AppColors.success;
      case 'Locked':
        background = AppColors.surface;
        foreground = AppColors.textMuted;
      default:
        background = AppColors.primaryContainer;
        foreground = AppColors.primaryDark;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLocked) ...[
            const Icon(
              Icons.lock_rounded,
              size: 12,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
