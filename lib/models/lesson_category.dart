import 'package:flutter/material.dart';

class LessonModule {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color themeColor;
  final List<String> signIds;
  final int estimatedMinutes;
  final int xpReward;

  const LessonModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.themeColor,
    required this.signIds,
    required this.estimatedMinutes,
    this.xpReward = 50,
  });
}

