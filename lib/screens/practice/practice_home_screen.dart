import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/packs/pack_repository.dart';
import '../../providers/progress_controller.dart';
import 'quiz_screen.dart';
import 'flashcards_screen.dart';
import 'review_queue_screen.dart';
import '../camera_test/camera_test_screen.dart';

class PracticeHomeScreen extends StatelessWidget {
  final ProgressController progressController;
  final PackRepository? packRepository;

  const PracticeHomeScreen({
    super.key,
    required this.progressController,
    this.packRepository,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Practice & Test'), elevation: 0),
      body: ListenableBuilder(
        listenable: progressController,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Banner
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Test Your Skills',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Reinforce your memory with quizzes, flashcard drills, and live camera testing.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.psychology_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatusPill(
                        icon: Icons.favorite_rounded,
                        text: 'Hearts: ${progressController.hearts}/5',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatusPill(
                        icon: Icons.schedule_rounded,
                        text:
                            'Due Reviews: ${progressController.dueReviewItems.length}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Review is never gated by hearts, so this stays open at 0 hearts.
                _buildModeCard(
                  context,
                  title: 'Leitner Review Queue',
                  subtitle:
                      'Review signs that are due — always available, even with no hearts left.',
                  icon: Icons.replay_rounded,
                  color: AppColors.primary,
                  badgeText: '${progressController.dueReviewItems.length} due',
                  badgeColor: AppColors.primary,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => ReviewQueueScreen(
                              progressController: progressController,
                              packRepository: packRepository,
                            ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),

                const Text(
                  'Practice Modes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),

                // Mode 1: Camera Testing
                _buildModeCard(
                  context,
                  title: 'Live Camera Test',
                  subtitle:
                      'Perform signs in front of the camera and get instant AI feedback.',
                  icon: Icons.camera_alt_rounded,
                  color: AppColors.primary,
                  badgeText: 'RECOMMENDED',
                  badgeColor: AppColors.accent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => CameraTestScreen(
                              progressController: progressController,
                            ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Mode 2: Speed Quiz
                _buildModeCard(
                  context,
                  title: 'Speed Quiz',
                  subtitle:
                      'Fast-paced multiple choice questions to test your recognition.',
                  icon: Icons.quiz_rounded,
                  color: AppColors.secondary,
                  badgeText: '+15 XP per correct',
                  badgeColor: AppColors.secondary,
                  notice:
                      progressController.canPractice
                          ? null
                          : 'Hearts empty: no hearts left for new practice. '
                              'Open the Leitner Review Queue above to keep '
                              'reviewing — review is never gated by hearts.',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => QuizScreen(
                              progressController: progressController,
                            ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Mode 3: Flashcards
                _buildModeCard(
                  context,
                  title: 'Interactive Flashcards',
                  subtitle:
                      'Swipe and flip through signs to strengthen active recall.',
                  icon: Icons.style_rounded,
                  color: AppColors.accentDark,
                  badgeText: 'CASUAL DRILL',
                  badgeColor: AppColors.accentDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => FlashcardsScreen(
                              progressController: progressController,
                            ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusPill({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String badgeText,
    required Color badgeColor,
    String? notice,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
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
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      if (notice != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          notice,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDark,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
