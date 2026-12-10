import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_saya/data/repositories/progress_repository.dart';
import 'package:sign_saya/domain/domain.dart';
import 'package:sign_saya/providers/progress_controller.dart';

import '../support/fake_progress_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateOnly(2026, 3, 4);

  group('migrateV1', () {
    test('preserves xp, streak, lessons and camera tests', () {
      final state = migrateV1({
        'signsaya_xp': 120,
        'signsaya_streak': 4,
        'signsaya_last_active_date': '2026-03-04',
        'signsaya_mastered_signs': ['sign_a', 'asl_sign_b'],
        'signsaya_completed_lessons': ['lesson_1'],
        'signsaya_camera_tests': 7,
      }, today);

      expect(state.totalXp, 120);
      expect(state.streakDays, 4);
      expect(state.today, today);
      expect(state.completedLessonIds, {'lesson_1'});
      expect(state.cameraAttemptsPassed, 7);
      expect(state.cameraAttemptsFailed, 0);
    });

    test('prefixes unprefixed sign ids without double-prefixing', () {
      final state = migrateV1({
        'signsaya_mastered_signs': ['sign_a', 'asl_sign_b', 'fsl_sign_c'],
      }, today);

      expect(state.masteredSignIds, {'asl_sign_a', 'asl_sign_b', 'fsl_sign_c'});
    });

    test('coerces defensive value types', () {
      final state = migrateV1({
        'signsaya_xp': 95.9,
        'signsaya_streak': '3',
        'signsaya_last_active_date': '2026-03-03T10:30:00',
        'signsaya_mastered_signs': <Object?>['sign_x', 42],
        'signsaya_completed_lessons': 'lesson_9',
        'signsaya_camera_tests': true,
      }, today);

      expect(state.totalXp, 95);
      expect(state.streakDays, 3);
      expect(state.today, DateOnly(2026, 3, 3));
      expect(state.masteredSignIds, {'asl_sign_x', 'asl_42'});
      expect(state.completedLessonIds, {'lesson_9'});
      expect(state.cameraAttemptsPassed, 1);
    });

    test('empty raw map yields a fresh state for today', () {
      final state = migrateV1({}, today);

      expect(state.totalXp, 0);
      expect(state.streakDays, 0);
      expect(state.today, today);
      expect(state.masteredSignIds, isEmpty);
      expect(state.srsItems, isEmpty);
      expect(state.heartsRemainingAtLastLoss, maxHearts);
    });
  });

  group('SharedPreferencesProgressRepository', () {
    test('JSON round-trip is lossless for every field', () async {
      SharedPreferences.setMockInitialValues({});
      final dueAt = DateTime.utc(2026, 3, 10, 8, 30);
      final lossAt = DateTime.utc(2026, 3, 4, 9, 15, 30);
      final original = ProgressState(
        today: today,
        totalXp: 340,
        xpToday: 25,
        streakDays: 6,
        freezesHeld: 2,
        lastFreezeGrantDate: DateOnly(2026, 3, 1),
        masteredSignIds: {'asl_sign_a', 'fsl_sign_c'},
        completedLessonIds: {'lesson_1', 'lesson_2'},
        completedUnitIds: {'unit_1'},
        cameraAttemptsPassed: 9,
        cameraAttemptsFailed: 3,
        lastHeartLossAt: lossAt,
        heartsRemainingAtLastLoss: 3,
        srsItems: {
          'asl_sign_a': SrsItem(signId: 'asl_sign_a', box: 3, dueAt: dueAt),
          'fsl_sign_c': SrsItem(
            signId: 'fsl_sign_c',
            box: 5,
            dueAt: dueAt,
            graduated: true,
          ),
        },
      );

      final repo = SharedPreferencesProgressRepository();
      await repo.save(original);
      final loaded = await repo.load(now: DateTime(2026, 3, 4));

      expect(loaded.totalXp, original.totalXp);
      expect(loaded.xpToday, original.xpToday);
      expect(loaded.today, original.today);
      expect(loaded.streakDays, original.streakDays);
      expect(loaded.freezesHeld, original.freezesHeld);
      expect(loaded.lastFreezeGrantDate, original.lastFreezeGrantDate);
      expect(loaded.masteredSignIds, original.masteredSignIds);
      expect(loaded.completedLessonIds, original.completedLessonIds);
      expect(loaded.completedUnitIds, original.completedUnitIds);
      expect(loaded.cameraAttemptsPassed, original.cameraAttemptsPassed);
      expect(loaded.cameraAttemptsFailed, original.cameraAttemptsFailed);
      expect(loaded.lastHeartLossAt, lossAt);
      expect(
        loaded.heartsRemainingAtLastLoss,
        original.heartsRemainingAtLastLoss,
      );
      expect(loaded.srsItems, original.srsItems);
    });

    test('first load migrates v1, persists v2 and leaves v1 intact', () async {
      SharedPreferences.setMockInitialValues({
        'signsaya_xp': 80,
        'signsaya_streak': 2,
        'signsaya_last_active_date': '2026-03-04',
        'signsaya_mastered_signs': ['sign_a'],
        'signsaya_completed_lessons': ['lesson_1'],
        'signsaya_camera_tests': 5,
      });

      final repo = SharedPreferencesProgressRepository();
      final loaded = await repo.load(now: DateTime(2026, 3, 4));

      expect(loaded.totalXp, 80);
      expect(loaded.streakDays, 2);
      expect(loaded.masteredSignIds, {'asl_sign_a'});
      expect(loaded.completedLessonIds, {'lesson_1'});
      expect(loaded.cameraAttemptsPassed, 5);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('signsaya_progress_v2'), isNotNull);
      // v1 keys are left intact by migration.
      expect(prefs.getInt('signsaya_xp'), 80);
      expect(prefs.getStringList('signsaya_mastered_signs'), ['sign_a']);
    });

    test('clear removes v2 and v1 so the next load is initial', () async {
      SharedPreferences.setMockInitialValues({
        'signsaya_xp': 80,
        'signsaya_mastered_signs': ['sign_a'],
      });
      final repo = SharedPreferencesProgressRepository();
      await repo.load(now: DateTime(2026, 3, 4));

      await repo.clear();
      final loaded = await repo.load(now: DateTime(2026, 3, 4));

      expect(loaded.totalXp, 0);
      expect(loaded.today, today);
      expect(loaded.masteredSignIds, isEmpty);
    });

    test('load with no stored data returns the initial state', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPreferencesProgressRepository();

      final loaded = await repo.load(now: DateTime(2026, 3, 4));

      expect(loaded.today, today);
      expect(loaded.totalXp, 0);
      expect(loaded.streakDays, 0);
    });
  });

  group('ProgressController with FakeProgressRepository', () {
    late DateTime now;
    late FakeProgressRepository fake;
    late ProgressController controller;

    setUp(() async {
      now = DateTime(2026, 3, 4, 12);
      fake = FakeProgressRepository();
      controller = ProgressController(repository: fake, clock: () => now);
      await controller.init();
    });

    test('markSignMastered awards first-learn XP only once', () async {
      await controller.markSignMastered('asl_sign_a');
      await controller.markSignMastered('asl_sign_a');

      expect(controller.masteredSigns, {'asl_sign_a'});
      expect(controller.xp, firstLearnSignXp);
      expect(controller.xpToday, firstLearnSignXp);
      expect(controller.streak, 1);
      expect(controller.state.masteredSignIds, {'asl_sign_a'});
    });

    test('addXp awards lifetime and today XP through domain rules', () async {
      await controller.addXp(30);

      expect(controller.xp, 30);
      expect(controller.xpToday, 30);
      expect(controller.dailyGoalProgress, closeTo(30 / 50, 1e-9));
    });

    test('loseOneHeart decreases hearts and blocks practice at zero', () async {
      expect(controller.hearts, maxHearts);
      expect(controller.canPractice, isTrue);

      for (var i = 0; i < maxHearts; i++) {
        await controller.loseOneHeart();
      }

      expect(controller.hearts, 0);
      expect(controller.canPractice, isFalse);

      // Losing another heart at zero is a no-op in the domain.
      await controller.loseOneHeart();
      expect(controller.hearts, 0);
    });

    test('failed review queues the sign for review again', () async {
      await controller.recordReview('asl_sign_a', ReviewOutcome.fail);

      final item = controller.state.srsItems['asl_sign_a'];
      expect(item, isNotNull);
      expect(item!.box, LeitnerScheduler.minBox);
      expect(item.dueAt, now.add(LeitnerScheduler.box1Interval));
      expect(controller.dueReviewItems, isEmpty);

      now = now.add(const Duration(minutes: 11));
      expect(controller.dueReviewItems.map((i) => i.signId), ['asl_sign_a']);
    });

    test('passing camera attempt updates counts, mastery and SRS', () async {
      await controller.recordCameraAttempt(signId: 'asl_sign_b', passed: true);

      expect(controller.cameraTestsCount, 1);
      expect(controller.state.cameraAttemptsFailed, 0);
      expect(controller.masteredSigns, contains('asl_sign_b'));
      expect(controller.state.srsItems['asl_sign_b'], isNotNull);
      expect(controller.unlockedAchievements, contains(firstSignAchievementId));
    });

    test(
      'markUnitCompleted records the unit and awards the bonus once',
      () async {
        await controller.markUnitCompleted('unit_1');
        await controller.markUnitCompleted('unit_1');

        expect(controller.state.completedUnitIds, {'unit_1'});
        expect(controller.xp, unitCompletionBonusXp);
        expect(
          controller.unlockedAchievements,
          contains(firstUnitAchievementId),
        );
      },
    );

    test('reset returns to the initial state and clears the fake', () async {
      await controller.markSignMastered('asl_sign_a');
      await controller.loseOneHeart();
      expect(controller.xp, greaterThan(0));

      await controller.reset();

      expect(controller.state.totalXp, 0);
      expect(controller.state.today, today);
      expect(controller.state.masteredSignIds, isEmpty);
      expect(controller.hearts, maxHearts);
      expect(fake.storedState, isNull);
      expect((await fake.load(now: now)).totalXp, 0);
    });
  });
}
