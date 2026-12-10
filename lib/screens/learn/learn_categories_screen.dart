import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/lessons_data.dart';
import '../../data/signs_dataset.dart';
import '../../models/lesson_category.dart';
import '../../providers/progress_controller.dart';
import 'lesson_detail_screen.dart';

class LearnCategoriesScreen extends StatelessWidget {
  final ProgressController progressController;

  const LearnCategoriesScreen({
    super.key,
    required this.progressController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progressController,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Learn Sign Language'),
            elevation: 0,
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: LessonsData.modules.length,
            itemBuilder: (ctx, index) {
              final module = LessonsData.modules[index];
              return _buildModuleCard(context, module);
            },
          ),
        );
      },
    );
  }

  Widget _buildModuleCard(BuildContext context, LessonModule module) {
    final isCompleted = progressController.completedLessons.contains(module.id);
    final totalSigns = module.signIds.length;
    final masteredCount = module.signIds
        .where((id) => progressController.masteredSigns.contains(id))
        .length;
    final progressRatio = totalSigns > 0 ? (masteredCount / totalSigns) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCompleted ? AppColors.success.withValues(alpha: 0.4) : AppColors.cardBorder,
          width: isCompleted ? 1.5 : 1.0,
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
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LessonDetailScreen(
                  module: module,
                  progressController: progressController,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Icon, Title & Completion Check
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: module.themeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(module.icon, color: module.themeColor, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            module.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            module.subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.successContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_rounded, color: AppColors.success, size: 18),
                      )
                    else
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 24),
                  ],
                ),
                const SizedBox(height: 16),

                // Preview symbols row
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: module.signIds.take(6).map((id) {
                    final sign = SignsDataset.getById(id);
                    if (sign == null) return const SizedBox.shrink();
                    final isSignMastered = progressController.masteredSigns.contains(id);

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSignMastered
                            ? AppColors.primaryContainer
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        sign.symbol,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSignMastered
                              ? AppColors.primaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progressRatio,
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCompleted ? AppColors.success : module.themeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Bottom Meta Row: Signs count & XP reward
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$masteredCount of $totalSigns signs learned',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          '${module.estimatedMinutes} min',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.bolt_rounded, size: 14, color: AppColors.accentDark),
                        const SizedBox(width: 2),
                        Text(
                          '+${module.xpReward} XP',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

