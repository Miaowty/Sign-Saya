import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/provenance_badge.dart';
import '../../data/models/lesson.dart';
import '../../data/models/sign_entry.dart';
import '../../data/models/sign_pack.dart';
import '../../data/models/unit.dart';
import '../../data/packs/pack_repository.dart';
import '../../domain/srs/leitner_scheduler.dart';
import '../../domain/unlocking_rules.dart';
import '../../providers/progress_controller.dart';

/// Detail screen for a single [Unit] within a sign pack.
///
/// Shows the unit header and its lessons in order. Lessons unlock
/// sequentially via [isLessonUnlocked]: a later lesson stays locked until
/// the previous lesson is completed. Tapping an unlocked lesson opens the
/// inline lesson runner, which walks the lesson's signs in order.
class UnitDetailScreen extends StatelessWidget {
  /// Unit whose lessons are listed.
  final Unit unit;

  /// Source of progress/locking state.
  final ProgressController progressController;

  /// Pack the unit belongs to, when known. Used for the experimental
  /// banner; resolved from [packRepository] when omitted.
  final SignPack? pack;

  /// Repository used to resolve the pack and the lesson signs. Falls back
  /// to a repository holding only [pack], then to
  /// [PackRepository.instance].
  final PackRepository? packRepository;

  const UnitDetailScreen({
    super.key,
    required this.unit,
    required this.progressController,
    this.pack,
    this.packRepository,
  });

  PackRepository get _repository =>
      packRepository ??
      (pack != null ? PackRepository([pack!]) : PackRepository.instance);

  @override
  Widget build(BuildContext context) {
    final repository = _repository;
    final effectivePack = pack ?? repository.packFor(unit.language);
    final color = unitColorForToken(unit.themeToken);
    final icon = unitIconForToken(unit.themeToken);

    return ListenableBuilder(
      listenable: progressController,
      builder: (context, _) {
        final completedLessonIds = progressController.state.completedLessonIds;
        final lessonIds = unit.lessons.map((lesson) => lesson.id).toList();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text(unit.title), elevation: 0),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          unit.subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (effectivePack != null) ...[
                const SizedBox(height: 16),
                ExperimentalPackBanner(pack: effectivePack),
              ],
              const SizedBox(height: 20),
              if (unit.lessons.isEmpty)
                const Text(
                  'No lessons in this unit yet.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (var index = 0; index < unit.lessons.length; index++)
                  _buildLessonCard(
                    context,
                    unit.lessons[index],
                    index,
                    lessonIds,
                    completedLessonIds,
                    repository,
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLessonCard(
    BuildContext context,
    Lesson lesson,
    int index,
    List<String> lessonIds,
    Set<String> completedLessonIds,
    PackRepository repository,
  ) {
    final unlocked = isLessonUnlocked(index, lessonIds, completedLessonIds);
    final completed = completedLessonIds.contains(lesson.id);
    final color = unitColorForToken(unit.themeToken);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: unlocked ? AppColors.surface : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (!unlocked) {
              final previousTitle =
                  index > 0 ? unit.lessons[index - 1].title : null;
              final message =
                  previousTitle != null
                      ? 'Complete "$previousTitle" first to unlock "${lesson.title}".'
                      : 'Complete the previous lesson first to unlock "${lesson.title}".';
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(message)));
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => _LessonRunnerScreen(
                      lesson: lesson,
                      unit: unit,
                      progressController: progressController,
                      packRepository: repository,
                    ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color:
                        unlocked
                            ? color.withValues(alpha: 0.12)
                            : AppColors.textMuted.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    !unlocked
                        ? Icons.lock_rounded
                        : (completed
                            ? Icons.check_rounded
                            : Icons.play_arrow_rounded),
                    color: unlocked ? color : AppColors.textMuted,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color:
                              unlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lesson.signIds.length} signs · +${lesson.xpReward} XP',
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              unlocked
                                  ? AppColors.textSecondary
                                  : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!unlocked)
                  const Icon(
                    Icons.lock_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  )
                else if (completed)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 20,
                  )
                else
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
}

/// Sequential runner for one [Lesson]'s signs.
///
/// Shows one sign at a time in `lesson.signIds` order (unresolvable ids are
/// skipped). "Got it" masters the sign; "Need review" records a failed
/// review so the sign enters Leitner Box 1. Completing the final sign marks
/// the lesson completed exactly once per run — and the unit completed when
/// the lesson is the unit's checkpoint — then returns to the unit detail.
class _LessonRunnerScreen extends StatefulWidget {
  final Lesson lesson;
  final Unit unit;
  final ProgressController progressController;
  final PackRepository packRepository;

  const _LessonRunnerScreen({
    required this.lesson,
    required this.unit,
    required this.progressController,
    required this.packRepository,
  });

  @override
  State<_LessonRunnerScreen> createState() => _LessonRunnerScreenState();
}

class _LessonRunnerScreenState extends State<_LessonRunnerScreen> {
  late final List<SignEntry> _signs;
  int _currentIndex = 0;

  /// Guards against double taps so each sign action and the final lesson
  /// completion are applied exactly once per run.
  bool _handlingAction = false;

  @override
  void initState() {
    super.initState();
    _signs =
        widget.lesson.signIds
            .map(widget.packRepository.signById)
            .whereType<SignEntry>()
            .toList();
  }

  Future<void> _advance({required bool mastered}) async {
    if (_handlingAction || _signs.isEmpty) return;
    _handlingAction = true;
    final sign = _signs[_currentIndex];

    if (mastered) {
      await widget.progressController.markSignMastered(sign.id);
    } else {
      await widget.progressController.recordReview(sign.id, ReviewOutcome.fail);
    }

    if (!mounted) return;

    if (_currentIndex < _signs.length - 1) {
      setState(() {
        _currentIndex += 1;
        _handlingAction = false;
      });
      return;
    }

    await widget.progressController.markLessonCompleted(
      widget.lesson.id,
      widget.lesson.xpReward,
    );
    if (widget.lesson.id == widget.unit.checkpointLessonId) {
      await widget.progressController.markUnitCompleted(widget.unit.id);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_signs.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(widget.lesson.title), elevation: 0),
        body: const Center(
          child: Text(
            'No signs available for this lesson.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final sign = _signs[_currentIndex];
    final color = unitColorForToken(widget.unit.themeToken);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.lesson.title),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentIndex + 1} / ${_signs.length}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _signs.length,
            backgroundColor: AppColors.cardBorder,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 4,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Text(
                        sign.symbol,
                        style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    sign.gloss,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sign.description,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'How to form this sign',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < sign.fingerSteps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              sign.fingerSteps[i],
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Palm orientation: ${sign.palmOrientation}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ProvenanceBadge(provenance: sign.provenance),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _advance(mastered: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Need review',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _advance(mastered: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Got it',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
