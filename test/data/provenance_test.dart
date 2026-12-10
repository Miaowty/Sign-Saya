import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/core/constants/app_colors.dart';
import 'package:sign_saya/core/theme/app_theme.dart';
import 'package:sign_saya/core/theme/app_tokens.dart';
import 'package:sign_saya/core/widgets/provenance_badge.dart';
import 'package:sign_saya/data/models/provenance.dart';
import 'package:sign_saya/data/packs/asl_pack.dart';
import 'package:sign_saya/data/packs/fsl_pack.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';

Future<void> _pumpBadge(
  WidgetTester tester, {
  required Provenance provenance,
  bool compact = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ProvenanceBadge(provenance: provenance, compact: compact),
      ),
    ),
  );
}

void main() {
  group('brand tokens', () {
    test('AppTokens reconcile brand green, teal secondary and amber warning', () {
      expect(AppTokens.brandGreen, const Color(0xFF2D5016));
      expect(AppTokens.tealSecondary, const Color(0xFF0D9488));
      expect(AppTokens.amberWarning, const Color(0xFFF59E0B));
    });

    test('AppColors exposes brand green as primary and preserves teal', () {
      expect(AppColors.brandGreen, const Color(0xFF2D5016));
      expect(AppColors.primary, const Color(0xFF2D5016));
      expect(AppColors.tealSecondary, const Color(0xFF0D9488));
      expect(AppColors.secondary, const Color(0xFF0D9488));
      expect(AppColors.amberWarning, const Color(0xFFF59E0B));
      expect(AppColors.warning, const Color(0xFFF59E0B));
    });

    testWidgets('AppTheme color scheme uses brand green primary, teal secondary, red error', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      final theme = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
      expect(theme.colorScheme.primary, const Color(0xFF2D5016));
      expect(theme.colorScheme.secondary, const Color(0xFF0D9488));
      expect(theme.colorScheme.error, AppColors.error);
      expect(theme.primaryColor, const Color(0xFF2D5016));
    });
  });

  group('unit tokens', () {
    test('every unit themeToken in PackRepository resolves without throwing', () {
      final units = [
        for (final pack in PackRepository.instance.packs) ...pack.units,
      ];
      expect(units, isNotEmpty);
      for (final unit in units) {
        late Color color;
        late IconData icon;
        expect(
          () {
            color = unitColorForToken(unit.themeToken);
            icon = unitIconForToken(unit.themeToken);
          },
          returnsNormally,
          reason: '${unit.id} token "${unit.themeToken}" must resolve',
        );
        // Non-null is enforced by the return types; also assert a real icon.
        expect(icon.codePoint, isNonZero, reason: unit.id);
        expect(color, isNotNull);
      }
    });

    test('known tokens map to their expected colors and icons', () {
      expect(unitColorForToken('teal'), const Color(0xFF0D9488));
      expect(unitColorForToken('indigo'), const Color(0xFF6366F1));
      expect(unitColorForToken('amber'), const Color(0xFFF59E0B));
      expect(unitColorForToken('pink'), const Color(0xFFEC4899));
      expect(unitColorForToken('emerald'), const Color(0xFF10B981));
      expect(unitColorForToken('violet'), const Color(0xFF8B5CF6));
      expect(unitColorForToken('rose'), const Color(0xFFF43F5E));

      expect(unitIconForToken('teal'), Icons.front_hand);
      expect(unitIconForToken('indigo'), Icons.explore);
      expect(unitIconForToken('amber'), Icons.build);
      expect(unitIconForToken('pink'), Icons.flag);
      expect(unitIconForToken('emerald'), Icons.calculate);
      expect(unitIconForToken('violet'), Icons.waving_hand);
      expect(unitIconForToken('rose'), Icons.favorite);
    });

    test('unknown and empty tokens fall back deterministically, never throw', () {
      for (final token in ['', '   ', 'no-such-token', 'unknown']) {
        expect(() => unitColorForToken(token), returnsNormally);
        expect(() => unitIconForToken(token), returnsNormally);
        expect(unitColorForToken(token), AppTokens.brandGreen);
        expect(unitIconForToken(token), Icons.front_hand);
      }
    });

    test('token lookup is case- and whitespace-insensitive', () {
      expect(unitColorForToken(' TEAL '), const Color(0xFF0D9488));
      expect(unitColorForToken('Emerald'), const Color(0xFF10B981));
    });
  });

  group('ProvenanceBadge labels', () {
    testWidgets('prototype renders the persistent warning text', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(kind: ContentProvenance.prototype),
      );
      expect(
        find.text(
          'Prototype content — not verified against a published FSL source.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('prototype compact renders the short chip label', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(kind: ContentProvenance.prototype),
        compact: true,
      );
      expect(find.text('Prototype'), findsOneWidget);
      expect(
        find.text(
          'Prototype content — not verified against a published FSL source.',
        ),
        findsNothing,
      );
    });

    testWidgets('authorCaptured renders the author reference label', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(kind: ContentProvenance.authorCaptured),
      );
      expect(
        find.text('Reference captured by the project author'),
        findsOneWidget,
      );
    });

    testWidgets('learnerCalibrated renders the recorded-by-you label', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(kind: ContentProvenance.learnerCalibrated),
      );
      expect(find.text('Reference recorded by you'), findsOneWidget);
    });

    testWidgets('authoritative renders its source when present', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(
          kind: ContentProvenance.authoritative,
          source: 'Published FSL dictionary',
        ),
      );
      expect(find.text('Source: Published FSL dictionary'), findsOneWidget);
    });

    testWidgets('authoritative falls back when source is null', (tester) async {
      await _pumpBadge(
        tester,
        provenance: const Provenance(kind: ContentProvenance.authoritative),
      );
      expect(find.text('Source: Cited reference'), findsOneWidget);
    });

    testWidgets('a prototype sign always shows the persistent warning', (tester) async {
      // Tie the badge to a real SignEntry provenance from the FSL pack.
      final sign = fslPack.signs.first;
      expect(sign.provenance.kind, ContentProvenance.prototype);
      await _pumpBadge(tester, provenance: sign.provenance);
      expect(
        find.text(
          'Prototype content — not verified against a published FSL source.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an ASL authorCaptured sign shows the author label', (tester) async {
      final sign = aslPack.signs.first;
      expect(sign.provenance.kind, ContentProvenance.authorCaptured);
      await _pumpBadge(tester, provenance: sign.provenance);
      expect(
        find.text('Reference captured by the project author'),
        findsOneWidget,
      );
    });
  });

  group('ExperimentalPackBanner', () {
    testWidgets('renders the warning banner for the experimental FSL pack', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ExperimentalPackBanner(pack: fslPack)),
        ),
      );
      expect(
        find.text(
          'Experimental pack — prototype content pending Deaf-community review.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders nothing for the shipped ASL pack', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ExperimentalPackBanner(pack: aslPack)),
        ),
      );
      expect(
        find.text(
          'Experimental pack — prototype content pending Deaf-community review.',
        ),
        findsNothing,
      );
    });

    test('pack statuses are experimental for FSL and shipped for ASL', () {
      expect(fslPack.status.name, 'experimental');
      expect(aslPack.status.name, 'shipped');
    });
  });
}
