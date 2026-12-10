import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/sign_language.dart';
import '../../data/packs/pack_repository.dart';
import '../../domain/domain.dart';
import '../../providers/progress_controller.dart';

class ProfileScreen extends StatelessWidget {
  final ProgressController progressController;
  final PackRepository? packRepository;

  const ProfileScreen({
    super.key,
    required this.progressController,
    this.packRepository,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progressController,
      builder: (context, _) {
        final units = (packRepository ?? PackRepository.instance)
            .unitsForLanguage(SignLanguage.asl);
        final completedUnitIds = progressController.state.completedUnitIds;
        final completedUnits =
            units.where((unit) => completedUnitIds.contains(unit.id)).length;
        final unlockedAchievements = progressController.unlockedAchievements;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('My Profile & Stats'), elevation: 0),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Avatar & Level Header
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.primary, AppColors.secondary],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.sign_language_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Signer Explorer',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Level ${progressController.level} Signer',
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Level Progress Bar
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Level Progress',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${progressController.xp % 100} / 100 XP to Level ${progressController.level + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progressController.levelProgress,
                          minHeight: 10,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Daily Goal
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Daily Goal',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${progressController.xpToday} / $defaultDailyGoalXp XP',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progressController.dailyGoalProgress,
                          minHeight: 10,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Hearts, Streak, Freezes & Due Reviews
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildMiniStat(
                          icon: Icons.favorite_rounded,
                          color: AppColors.error,
                          bg: AppColors.errorContainer,
                          value: '${progressController.hearts}/5',
                          label: 'Hearts',
                        ),
                      ),
                      Expanded(
                        child: _buildMiniStat(
                          icon: Icons.local_fire_department_rounded,
                          color: AppColors.streakOrange,
                          bg: AppColors.streakOrange.withValues(alpha: 0.12),
                          value: '${progressController.streak}d',
                          label: 'Streak',
                        ),
                      ),
                      Expanded(
                        child: _buildMiniStat(
                          icon: Icons.shield_rounded,
                          color: AppColors.secondary,
                          bg: AppColors.secondaryContainer,
                          value: '${progressController.state.freezesHeld}',
                          label: 'Streak Freezes',
                        ),
                      ),
                      Expanded(
                        child: _buildMiniStat(
                          icon: Icons.schedule_rounded,
                          color: AppColors.primary,
                          bg: AppColors.primaryContainer,
                          value: '${progressController.dueReviewItems.length}',
                          label: 'Due Reviews',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4-Card Stats Grid
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStatCard(
                      title: 'Total XP',
                      value: '${progressController.xp}',
                      icon: Icons.bolt_rounded,
                      color: AppColors.accentDark,
                      bg: AppColors.accent.withValues(alpha: 0.12),
                    ),
                    _buildStatCard(
                      title: 'Day Streak',
                      value: '${progressController.streak} Days',
                      icon: Icons.local_fire_department_rounded,
                      color: AppColors.streakOrange,
                      bg: AppColors.streakOrange.withValues(alpha: 0.12),
                    ),
                    _buildStatCard(
                      title: 'Signs Mastered',
                      value: '${progressController.masteredSigns.length}',
                      icon: Icons.pan_tool_rounded,
                      color: AppColors.primary,
                      bg: AppColors.primaryContainer,
                    ),
                    _buildStatCard(
                      title: 'Camera Tests',
                      value: '${progressController.cameraTestsCount}',
                      icon: Icons.camera_alt_rounded,
                      color: AppColors.secondary,
                      bg: AppColors.secondaryContainer,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Unit Completion Progress (ASL pack)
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Unit Progress',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '$completedUnits/${units.length} units completed',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value:
                              units.isEmpty ? 0 : completedUnits / units.length,
                          minHeight: 10,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (final unit in units)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: unitColorForToken(unit.themeToken),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      unit.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            completedUnitIds.contains(unit.id)
                                                ? AppColors.textPrimary
                                                : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  if (completedUnitIds.contains(unit.id))
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.success,
                                      size: 16,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value:
                                      completedUnitIds.contains(unit.id)
                                          ? 1
                                          : 0,
                                  minHeight: 6,
                                  backgroundColor: AppColors.surfaceVariant,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    unitColorForToken(unit.themeToken),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Achievements Section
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
                      const Text(
                        'Achievements',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < allAchievementIds.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 24,
                            color: AppColors.surfaceVariant,
                          ),
                        _buildAchievementTile(
                          icon: _achievementInfo(allAchievementIds[i]).icon,
                          title: _achievementInfo(allAchievementIds[i]).title,
                          subtitle:
                              _achievementInfo(allAchievementIds[i]).subtitle,
                          isUnlocked: unlockedAchievements.contains(
                            allAchievementIds[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Reset Data Action
                TextButton.icon(
                  onPressed: () => _confirmReset(context),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  label: const Text(
                    'Reset Progress Data',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required Color color,
    required Color bg,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  ({String title, String subtitle, IconData icon}) _achievementInfo(String id) {
    switch (id) {
      case firstSignAchievementId:
        return (
          title: 'First Sign',
          subtitle: 'Learn your first sign',
          icon: Icons.star_rounded,
        );
      case tenSignsAchievementId:
        return (
          title: 'Ten Signs',
          subtitle: 'Master 10 signs',
          icon: Icons.workspace_premium_rounded,
        );
      case sevenDayStreakAchievementId:
        return (
          title: 'Seven-Day Streak',
          subtitle: 'Reach a 7-day streak',
          icon: Icons.local_fire_department_rounded,
        );
      case firstUnitAchievementId:
        return (
          title: 'First Unit',
          subtitle: 'Complete your first unit',
          icon: Icons.emoji_events_rounded,
        );
      case cameraVisionHeroAchievementId:
        return (
          title: 'Camera Vision Hero',
          subtitle: 'Pass 5 camera tests',
          icon: Icons.camera_alt_rounded,
        );
      case level5AchievementId:
        return (
          title: 'Level 5',
          subtitle: 'Reach level 5',
          icon: Icons.military_tech_rounded,
        );
      default:
        return (title: id, subtitle: '', icon: Icons.verified_rounded);
    }
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isUnlocked,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color:
                isUnlocked
                    ? AppColors.primaryContainer
                    : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 22,
              color: isUnlocked ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color:
                      isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color:
                      isUnlocked
                          ? AppColors.textSecondary
                          : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (isUnlocked)
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: 20,
          )
        else
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.textMuted,
            size: 18,
          ),
      ],
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Reset All Progress?'),
            content: const Text(
              'This will clear your XP, streak, and mastered sign history. This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  progressController.reset();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reset Progress'),
              ),
            ],
          ),
    );
  }
}
