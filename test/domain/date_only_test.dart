import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/date_only.dart';

void main() {
  group('DateOnly.parseIso / toIso', () {
    test('round-trips a padded ISO date', () {
      final date = DateOnly.parseIso('2026-03-09');
      expect(date.year, 2026);
      expect(date.month, 3);
      expect(date.day, 9);
      expect(date.toIso(), '2026-03-09');
    });

    test('accepts leap day in a leap year', () {
      expect(DateOnly.parseIso('2024-02-29').toIso(), '2024-02-29');
    });

    test('zero-pads in toIso', () {
      expect(DateOnly(2026, 1, 5).toIso(), '2026-01-05');
    });

    test('rejects nonexistent calendar dates', () {
      expect(() => DateOnly.parseIso('2023-02-29'), throwsFormatException);
      expect(() => DateOnly.parseIso('2025-04-31'), throwsFormatException);
      expect(() => DateOnly.parseIso('2025-13-01'), throwsFormatException);
      expect(() => DateOnly.parseIso('2025-00-10'), throwsFormatException);
      expect(() => DateOnly.parseIso('2025-01-00'), throwsFormatException);
    });

    test('rejects malformed input', () {
      expect(() => DateOnly.parseIso(''), throwsFormatException);
      expect(() => DateOnly.parseIso('2025/01/05'), throwsFormatException);
      expect(() => DateOnly.parseIso('2025-1-5'), throwsFormatException);
      expect(
        () => DateOnly.parseIso('2025-01-05T10:00'),
        throwsFormatException,
      );
      expect(() => DateOnly.parseIso('hello'), throwsFormatException);
    });

    test('constructor rejects invalid dates', () {
      expect(() => DateOnly(2025, 13, 1), throwsArgumentError);
      expect(() => DateOnly(2025, 2, 30), throwsArgumentError);
      expect(() => DateOnly(2100, 2, 29), throwsArgumentError);
    });

    test('tryParseIso returns null instead of throwing', () {
      expect(DateOnly.tryParseIso('2025-02-29'), isNull);
      expect(DateOnly.tryParseIso('2024-02-29'), isNotNull);
    });
  });

  group('DateOnly equality and ordering', () {
    test('equal dates are equal with equal hash codes', () {
      expect(DateOnly(2026, 1, 1), DateOnly(2026, 1, 1));
      expect(DateOnly(2026, 1, 1).hashCode, DateOnly(2026, 1, 1).hashCode);
      expect(DateOnly(2026, 1, 1), isNot(DateOnly(2026, 1, 2)));
    });

    test('compareTo orders across month and year boundaries', () {
      final jan31 = DateOnly(2026, 1, 31);
      final feb1 = DateOnly(2026, 2, 1);
      final dec31 = DateOnly(2025, 12, 31);
      expect(jan31.compareTo(feb1), isNegative);
      expect(feb1.compareTo(jan31), isPositive);
      expect(jan31.compareTo(DateOnly(2026, 1, 31)), 0);
      expect(dec31.isBefore(jan31), isTrue);
      expect(feb1.isAfter(jan31), isTrue);
    });
  });

  group('DateOnly.daysBetween', () {
    test('is zero for the same day and signed when reversed', () {
      final a = DateOnly(2026, 5, 10);
      final b = DateOnly(2026, 5, 12);
      expect(a.daysBetween(a), 0);
      expect(a.daysBetween(b), 2);
      expect(b.daysBetween(a), -2);
    });

    test('crosses month boundaries', () {
      expect(DateOnly(2026, 1, 31).daysBetween(DateOnly(2026, 2, 1)), 1);
      expect(DateOnly(2026, 1, 30).daysBetween(DateOnly(2026, 2, 2)), 3);
    });

    test('crosses year boundaries', () {
      expect(DateOnly(2025, 12, 31).daysBetween(DateOnly(2026, 1, 1)), 1);
      expect(DateOnly(2025, 12, 30).daysBetween(DateOnly(2026, 1, 2)), 3);
    });

    test('accounts for leap years', () {
      expect(DateOnly(2024, 2, 28).daysBetween(DateOnly(2024, 3, 1)), 2);
      expect(DateOnly(2023, 2, 28).daysBetween(DateOnly(2023, 3, 1)), 1);
    });
  });

  group('DateOnly.addDays', () {
    test('shifts across month, leap-day, and year boundaries', () {
      expect(DateOnly(2026, 1, 31).addDays(1), DateOnly(2026, 2, 1));
      expect(DateOnly(2024, 2, 28).addDays(1), DateOnly(2024, 2, 29));
      expect(DateOnly(2025, 12, 31).addDays(1), DateOnly(2026, 1, 1));
      expect(DateOnly(2026, 3, 1).addDays(-1), DateOnly(2026, 2, 28));
    });
  });
}
