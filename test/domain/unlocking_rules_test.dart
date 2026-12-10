import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/unlocking_rules.dart';

void main() {
  group('isUnitUnlocked', () {
    test('a unit with no prerequisite is always unlocked', () {
      expect(isUnitUnlocked('unit-1', null, {}), isTrue);
      expect(isUnitUnlocked('unit-1', null, {'unit-0'}), isTrue);
    });

    test('a unit unlocks once its prerequisite is completed', () {
      expect(isUnitUnlocked('unit-2', 'unit-1', {'unit-1'}), isTrue);
      expect(isUnitUnlocked('unit-2', 'unit-1', {'unit-1', 'unit-9'}), isTrue);
    });

    test('a unit stays locked while its prerequisite is incomplete', () {
      expect(isUnitUnlocked('unit-2', 'unit-1', {}), isFalse);
      expect(isUnitUnlocked('unit-2', 'unit-1', {'unit-9'}), isFalse);
    });
  });

  group('isLessonUnlocked', () {
    const lessonIds = ['a', 'b', 'c'];

    test('the first lesson is always unlocked', () {
      expect(isLessonUnlocked(0, lessonIds, {}), isTrue);
      expect(isLessonUnlocked(0, lessonIds, {'a', 'b'}), isTrue);
    });

    test('later lessons need the previous lesson completed', () {
      expect(isLessonUnlocked(1, lessonIds, {}), isFalse);
      expect(isLessonUnlocked(1, lessonIds, {'a'}), isTrue);
      expect(isLessonUnlocked(2, lessonIds, {'a'}), isFalse);
      expect(isLessonUnlocked(2, lessonIds, {'a', 'b'}), isTrue);
    });

    test('completing a later lesson does not unlock earlier chain links', () {
      expect(isLessonUnlocked(1, lessonIds, {'c'}), isFalse);
      expect(isLessonUnlocked(2, lessonIds, {'c'}), isFalse);
    });

    test('out-of-range indices are never unlocked', () {
      expect(isLessonUnlocked(3, lessonIds, {'a', 'b', 'c'}), isFalse);
      expect(isLessonUnlocked(-1, lessonIds, {'a'}), isFalse);
    });
  });
}
