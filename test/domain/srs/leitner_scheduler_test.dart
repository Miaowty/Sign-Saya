import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/srs/leitner_scheduler.dart';
import 'package:sign_saya/domain/srs/srs_item.dart';

void main() {
  final t0 = DateTime(2026, 3, 9, 10, 30);

  SrsItem itemInBox(int box) =>
      SrsItem(signId: 'sign-$box', box: box, dueAt: t0);

  group('intervalForBox', () {
    test('maps boxes to 10min / 1d / 2d / 4d / 8d', () {
      expect(intervalForBox(1), const Duration(minutes: 10));
      expect(intervalForBox(2), const Duration(days: 1));
      expect(intervalForBox(3), const Duration(days: 2));
      expect(intervalForBox(4), const Duration(days: 4));
      expect(intervalForBox(5), const Duration(days: 8));
    });

    test('rejects boxes outside 1..5', () {
      expect(() => intervalForBox(0), throwsArgumentError);
      expect(() => intervalForBox(6), throwsArgumentError);
    });
  });

  group('scheduleReview on pass', () {
    test('advances 1->2 due in 1 day', () {
      final result = scheduleReview(itemInBox(1), ReviewOutcome.pass, t0);
      expect(result!.box, 2);
      expect(result.dueAt, t0.add(const Duration(days: 1)));
      expect(result.graduated, isFalse);
    });

    test('advances 2->3 due in 2 days', () {
      final result = scheduleReview(itemInBox(2), ReviewOutcome.pass, t0);
      expect(result!.box, 3);
      expect(result.dueAt, t0.add(const Duration(days: 2)));
    });

    test('advances 3->4 due in 4 days', () {
      final result = scheduleReview(itemInBox(3), ReviewOutcome.pass, t0);
      expect(result!.box, 4);
      expect(result.dueAt, t0.add(const Duration(days: 4)));
    });

    test('advances 4->5 due in 8 days', () {
      final result = scheduleReview(itemInBox(4), ReviewOutcome.pass, t0);
      expect(result!.box, 5);
      expect(result.dueAt, t0.add(const Duration(days: 8)));
    });

    test('passing box 5 graduates the item (null result)', () {
      expect(scheduleReview(itemInBox(5), ReviewOutcome.pass, t0), isNull);
    });

    test('reviewing a graduated item stays graduated', () {
      final graduated = SrsItem(
        signId: 'done',
        box: 5,
        dueAt: t0,
        graduated: true,
      );
      expect(scheduleReview(graduated, ReviewOutcome.fail, t0), isNull);
    });
  });

  group('scheduleReview on fail and shallowPass', () {
    test('fail resets to box 1 due in 10 minutes', () {
      final result = scheduleReview(itemInBox(4), ReviewOutcome.fail, t0);
      expect(result!.box, 1);
      expect(result.dueAt, t0.add(const Duration(minutes: 10)));
    });

    test('fail in box 1 stays in box 1 due in 10 minutes', () {
      final result = scheduleReview(itemInBox(1), ReviewOutcome.fail, t0);
      expect(result!.box, 1);
      expect(result.dueAt, t0.add(const Duration(minutes: 10)));
    });

    test('shallowPass demotes exactly like fail', () {
      final result = scheduleReview(
        itemInBox(3),
        ReviewOutcome.shallowPass,
        t0,
      );
      expect(result!.box, 1);
      expect(result.dueAt, t0.add(const Duration(minutes: 10)));
    });

    test('shallowPass in box 5 demotes instead of graduating', () {
      final result = scheduleReview(
        itemInBox(5),
        ReviewOutcome.shallowPass,
        t0,
      );
      expect(result, isNotNull);
      expect(result!.box, 1);
      expect(result.dueAt, t0.add(const Duration(minutes: 10)));
    });
  });

  test('scheduleReview never mutates the original item', () {
    final original = itemInBox(2);
    scheduleReview(original, ReviewOutcome.fail, t0);
    expect(original.box, 2);
    expect(original.dueAt, t0);
  });

  group('SrsItem.start', () {
    test('creates a box-1 item due immediately', () {
      final item = SrsItem.start('A', t0);
      expect(item.box, 1);
      expect(item.dueAt, t0);
      expect(item.graduated, isFalse);
      expect(item.isDueAt(t0), isTrue);
    });
  });

  group('dueItems', () {
    test('returns only items due at or before now, sorted by dueAt', () {
      final items = {
        'later': SrsItem(
          signId: 'later',
          box: 2,
          dueAt: t0.add(const Duration(days: 1)),
        ),
        'soon': SrsItem(
          signId: 'soon',
          box: 1,
          dueAt: t0.subtract(const Duration(minutes: 5)),
        ),
        'future': SrsItem(
          signId: 'future',
          box: 3,
          dueAt: t0.add(const Duration(hours: 1)),
        ),
        'now': SrsItem(signId: 'now', box: 1, dueAt: t0),
        'graduated': SrsItem(
          signId: 'graduated',
          box: 5,
          dueAt: t0.subtract(const Duration(days: 30)),
          graduated: true,
        ),
      };

      final due = dueItems(items, t0);

      expect(due.map((item) => item.signId).toList(), ['soon', 'now']);
    });

    test('empty map and all-future items yield an empty list', () {
      expect(dueItems(const {}, t0), isEmpty);
      final futureOnly = {
        'a': SrsItem(
          signId: 'a',
          box: 1,
          dueAt: t0.add(const Duration(minutes: 1)),
        ),
      };
      expect(dueItems(futureOnly, t0), isEmpty);
    });
  });
}
