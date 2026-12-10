import 'package:flutter/material.dart';

import '../../data/models/provenance.dart';
import '../../data/models/sign_pack.dart';
import '../constants/app_colors.dart';
import '../theme/app_tokens.dart';

/// Badge describing where a sign's content provenance comes from.
///
/// Prototype content always renders a persistent amber warning so an
/// unverified sign can never look like verified content. In [compact]
/// mode prototype content collapses to a short `Prototype` chip, and
/// the other kinds render in a smaller chip with the same labels.
class ProvenanceBadge extends StatelessWidget {
  const ProvenanceBadge({super.key, required this.provenance, this.compact = false});

  /// Provenance of the content being badged.
  final Provenance provenance;

  /// Whether to render the smaller chip variant.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    switch (provenance.kind) {
      case ContentProvenance.prototype:
        if (compact) {
          return _chip(
            icon: Icons.warning_amber_rounded,
            label: 'Prototype',
            background: AppTokens.amberWarning,
            foreground: AppColors.brandGreenDark,
            border: AppTokens.amberWarning,
          );
        }
        return _banner(
          icon: Icons.warning_amber_rounded,
          text: 'Prototype content — not verified against a published FSL source.',
        );
      case ContentProvenance.authorCaptured:
        return _chip(
          icon: Icons.info_outline,
          label: 'Reference captured by the project author',
          background: AppColors.surfaceVariant,
          foreground: AppColors.textSecondary,
          border: AppColors.cardBorder,
        );
      case ContentProvenance.learnerCalibrated:
        return _chip(
          icon: Icons.person_rounded,
          label: 'Reference recorded by you',
          background: AppColors.secondaryContainer,
          foreground: AppTokens.tealSecondaryDark,
          border: AppTokens.tealSecondary.withValues(alpha: 0.35),
        );
      case ContentProvenance.authoritative:
        return _chip(
          icon: Icons.menu_book_rounded,
          label: 'Source: ${provenance.source ?? 'Cited reference'}',
          background: AppColors.surfaceVariant,
          foreground: AppColors.textSecondary,
          border: AppColors.cardBorder,
        );
    }
  }

  Widget _banner({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTokens.amberWarning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTokens.amberWarning),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.accentDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
    required Color border,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: compact ? 11 : 12.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Amber warning banner shown for experimental (prototype) packs.
///
/// Renders nothing for shipped packs.
class ExperimentalPackBanner extends StatelessWidget {
  const ExperimentalPackBanner({super.key, required this.pack});

  /// Pack whose status decides whether the banner is shown.
  final SignPack pack;

  @override
  Widget build(BuildContext context) {
    if (pack.status != PackStatus.experimental) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTokens.amberWarning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTokens.amberWarning),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppColors.accentDark,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Experimental pack — prototype content pending Deaf-community review.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
