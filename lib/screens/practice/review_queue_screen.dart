import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/provenance_badge.dart';
import '../../data/packs/pack_repository.dart';
import '../../domain/domain.dart';
import '../../providers/progress_controller.dart';

/// Leitner review queue: walks through every sign currently due for
/// spaced-repetition review, one at a time.
///
/// Review is never gated by hearts, so this screen is reachable even when
/// the learner has run out of hearts for new practice.
class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({
    super.key,
    required this.progressController,
    this.packRepository,
  });

  /// Source of due SRS items and review recording.
  final ProgressController progressController;

  /// Resolves SRS sign ids to sign entries. Falls back to
  /// [PackRepository.instance] when null.
  final PackRepository? packRepository;

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  late final PackRepository _packRepository =
      widget.packRepository ?? PackRepository.instance;

  /// Sign ids due when the screen opened; the queue works through these.
  late final List<String> _initialDueSignIds =
      widget.progressController.dueReviewItems
          .map((item) => item.signId)
          .toList();

  final Set<String> _reviewedSignIds = {};
  bool _showHint = false;
  bool _isRecording = false;

  Future<void> _recordReview(SrsItem item, ReviewOutcome outcome) async {
    if (_isRecording) return;
    setState(() {
      _reviewedSignIds.add(item.signId);
      _showHint = false;
      _isRecording = true;
    });
    try {
      await widget.progressController.recordReview(item.signId, outcome);
    } finally {
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Leitner Review Queue'), elevation: 0),
      body: ListenableBuilder(
        listenable: widget.progressController,
        builder: (context, _) {
          final pending =
              widget.progressController.dueReviewItems
                  .where(
                    (item) =>
                        _initialDueSignIds.contains(item.signId) &&
                        !_reviewedSignIds.contains(item.signId),
                  )
                  .toList();

          if (_initialDueSignIds.isEmpty) {
            return _buildEmptyState(completed: false);
          }
          if (pending.isEmpty) {
            return _buildEmptyState(completed: true);
          }
          return _buildCurrentItem(context, pending.first, pending.length);
        },
      ),
    );
  }

  Widget _buildEmptyState({required bool completed}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            if (completed)
              const Text(
                'Review complete',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'All caught up! No signs due for review.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentItem(BuildContext context, SrsItem item, int remaining) {
    final sign = _packRepository.signById(item.signId);
    final reviewedCount = _reviewedSignIds.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Review ${reviewedCount + 1} of ${_initialDueSignIds.length}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$remaining due',
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Box ${item.box}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (sign != null) ...[
                      Text(
                        sign.symbol,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        sign?.gloss ?? item.signId,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (sign != null) ...[
                  const SizedBox(height: 12),
                  ProvenanceBadge(provenance: sign.provenance, compact: true),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _showHint = !_showHint;
                      });
                    },
                    child: Text(_showHint ? 'Hide hint' : 'Show hint'),
                  ),
                  if (_showHint) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'How to sign',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (sign.description.isNotEmpty)
                      Text(
                        sign.description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    for (final step in sign.fingerSteps)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          step,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    if (sign.palmOrientation.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Palm orientation: ${sign.palmOrientation}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ] else ...[
                  const SizedBox(height: 12),
                  const Text(
                    'This sign could not be loaded, but you can still '
                    'record how the review went.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'How did it go?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _isRecording
                          ? null
                          : () => _recordReview(item, ReviewOutcome.fail),
                  child: const Text('Still learning'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _isRecording
                          ? null
                          : () =>
                              _recordReview(item, ReviewOutcome.shallowPass),
                  child: const Text('Needed hint'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      _isRecording
                          ? null
                          : () => _recordReview(item, ReviewOutcome.pass),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
