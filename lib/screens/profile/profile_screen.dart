import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/progress_controller.dart';

class ProfileScreen extends StatelessWidget {
  final ProgressController progressController;

  const ProfileScreen({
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
            title: const Text('My Profile & Stats'),
            elevation: 0,
          ),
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
                          child: Text('🤟', style: TextStyle(fontSize: 44)),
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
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
                      _buildAchievementTile(
                        icon: '🌟',
                        title: 'First Step',
                        subtitle: 'Learned your first sign language gesture',
                        isUnlocked: progressController.masteredSigns.isNotEmpty,
                      ),
                      const Divider(height: 24, color: AppColors.surfaceVariant),
                      _buildAchievementTile(
                        icon: '📸',
                        title: 'Camera Vision Hero',
                        subtitle: 'Successfully passed 3 live camera tests',
                        isUnlocked: progressController.cameraTestsCount >= 3,
                      ),
                      const Divider(height: 24, color: AppColors.surfaceVariant),
                      _buildAchievementTile(
                        icon: '🔥',
                        title: 'Streak Master',
                        subtitle: 'Maintained a consecutive practice streak',
                        isUnlocked: progressController.streak >= 2,
                      ),
                      const Divider(height: 24, color: AppColors.surfaceVariant),
                      _buildAchievementTile(
                        icon: '🏆',
                        title: 'Sign Saya Scholar',
                        subtitle: 'Mastered 10 or more signs',
                        isUnlocked: progressController.masteredSigns.length >= 10,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Reset Data Action
                TextButton.icon(
                  onPressed: () => _confirmReset(context),
                  icon: const Icon(Icons.refresh_rounded, color: AppColors.error, size: 18),
                  label: const Text(
                    'Reset Progress Data',
                    style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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
    required String icon,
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
            color: isUnlocked
                ? AppColors.primaryContainer
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 22,
                color: isUnlocked ? Colors.black : Colors.grey,
              ),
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
                  color: isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: isUnlocked ? AppColors.textSecondary : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (isUnlocked)
          const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20)
        else
          const Icon(Icons.lock_outline_rounded, color: AppColors.textMuted, size: 18),
      ],
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

