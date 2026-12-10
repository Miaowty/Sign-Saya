import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/data/models/lesson.dart';
import 'package:sign_saya/data/models/provenance.dart';
import 'package:sign_saya/data/models/sign_entry.dart';
import 'package:sign_saya/data/models/sign_language.dart';
import 'package:sign_saya/data/models/sign_pack.dart';
import 'package:sign_saya/data/models/unit.dart';
import 'package:sign_saya/data/packs/asl_pack.dart';
import 'package:sign_saya/data/packs/fsl_pack.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';

void main() {
  group('SignLanguage', () {
    test('asl and fsl expose code, displayName, locale and prefix', () {
      expect(SignLanguage.asl.code, 'ASL');
      expect(SignLanguage.asl.displayName, 'American Sign Language');
      expect(SignLanguage.asl.locale, 'en');
      expect(SignLanguage.asl.prefix, 'asl');

      expect(SignLanguage.fsl.code, 'FSL');
      expect(SignLanguage.fsl.displayName, 'Filipino Sign Language');
      expect(SignLanguage.fsl.locale, 'en');
      expect(SignLanguage.fsl.prefix, 'fsl');
    });
  });

  group('PackRepository lookups', () {
    test('indexes packs by language and resolves signs/units by id', () {
      expect(packRepository.packFor(SignLanguage.asl), aslPack);
      expect(packRepository.packFor(SignLanguage.fsl), fslPack);
      expect(packRepository.byLanguage[SignLanguage.asl], aslPack);
      expect(packRepository.byLanguage[SignLanguage.fsl], fslPack);
      expect(
        packRepository.allPacks,
        containsAll(<SignPack>[aslPack, fslPack]),
      );

      final signA = packRepository.signById('asl_sign_a');
      expect(signA, isNotNull);
      expect(signA!.gloss, 'Letter A');
      expect(signA.language, SignLanguage.asl);
      expect(packRepository.signById('asl_no_such_sign'), isNull);

      final firstAslUnit = aslPack.units.first;
      expect(packRepository.unitById(firstAslUnit.id), firstAslUnit);
      expect(packRepository.unitById('no_such_unit'), isNull);

      expect(packRepository.signsForLanguage(SignLanguage.asl), aslPack.signs);
      expect(packRepository.unitsForLanguage(SignLanguage.fsl), fslPack.units);
      expect(
        packRepository.quizQuestionsForLanguage(SignLanguage.asl),
        aslPack.quizQuestions,
      );
      expect(
        packRepository.quizQuestionsForLanguage(SignLanguage.fsl),
        fslPack.quizQuestions,
      );
    });
  });

  group('every pack integrity', () {
    for (final pack in packRepository.packs) {
      group(pack.id, () {
        test('sign ids are language-prefixed and language agrees', () {
          for (final sign in pack.signs) {
            expect(
              sign.id,
              startsWith('${pack.language.prefix}_'),
              reason: '${sign.id} must start with ${pack.language.prefix}_',
            );
            expect(sign.language, pack.language);
          }
        });

        test('every lesson signId resolves inside the same pack', () {
          final signIds = pack.signs.map((s) => s.id).toSet();
          for (final unit in pack.units) {
            expect(unit.language, pack.language);
            for (final lesson in unit.lessons) {
              expect(lesson.language, pack.language);
              for (final signId in lesson.signIds) {
                expect(
                  signIds,
                  contains(signId),
                  reason: 'lesson ${lesson.id} references missing $signId',
                );
              }
            }
          }
        });

        test('prerequisite chain resolves to an earlier unit with no cycles', () {
          final byId = {for (final u in pack.units) u.id: u};
          final orders = pack.units.map((u) => u.order).toList();
          expect(
            orders.toSet().length,
            orders.length,
            reason: 'unit orders must be unique in ${pack.id}',
          );

          for (final unit in pack.units) {
            final prereqId = unit.prerequisiteUnitId;
            if (prereqId != null) {
              expect(byId.keys, contains(prereqId));
              expect(
                byId[prereqId]!.order,
                lessThan(unit.order),
                reason: '$prereqId must precede ${unit.id}',
              );
            }
            // Walk the chain: it must terminate within pack.units.length steps.
            var steps = 0;
            Unit? current = unit;
            while (current?.prerequisiteUnitId != null) {
              current = byId[current!.prerequisiteUnitId];
              steps++;
              expect(
                steps,
                lessThanOrEqualTo(pack.units.length),
                reason: 'prerequisite cycle detected from ${unit.id}',
              );
              expect(current, isNotNull);
            }
          }
          // Exactly the first unit (lowest order) has no prerequisite.
          final sorted = [...pack.units]
            ..sort((a, b) => a.order.compareTo(b.order));
          expect(sorted.first.prerequisiteUnitId, isNull);
          for (final unit in sorted.skip(1)) {
            expect(
              unit.prerequisiteUnitId,
              isNotNull,
              reason: '${unit.id} should chain to the previous unit',
            );
          }
        });

        test(
          'checkpointLessonId resolves to a checkpoint lesson in its unit',
          () {
            for (final unit in pack.units) {
              if (unit.lessons.isEmpty) continue;
              expect(
                unit.checkpointLessonId,
                isNotNull,
                reason: '${unit.id} has lessons but no checkpoint',
              );
              final checkpoint =
                  unit.lessons
                      .where((l) => l.id == unit.checkpointLessonId)
                      .toList();
              expect(
                checkpoint,
                hasLength(1),
                reason: '${unit.checkpointLessonId} not in ${unit.id}',
              );
              expect(checkpoint.single.type, LessonType.checkpoint);
            }
          },
        );

        test('every quiz question resolves with a valid correctIndex', () {
          final signIds = pack.signs.map((s) => s.id).toSet();
          final unitIds = pack.units.map((u) => u.id).toSet();
          for (final q in pack.quizQuestions) {
            expect(q.language, pack.language);
            expect(
              signIds,
              contains(q.signId),
              reason: 'quiz ${q.id} signId ${q.signId} missing',
            );
            expect(
              unitIds,
              contains(q.unitId),
              reason: 'quiz ${q.id} unitId ${q.unitId} missing',
            );
            expect(q.options.length, greaterThanOrEqualTo(2));
            expect(q.correctIndex, greaterThanOrEqualTo(0));
            expect(q.correctIndex, lessThan(q.options.length));
          }
        });

        test('pack has signs, units, lessons and quiz questions', () {
          expect(pack.signs, isNotEmpty);
          expect(pack.units, isNotEmpty);
          expect(pack.units.expand((u) => u.lessons), isNotEmpty);
          expect(pack.quizQuestions, isNotEmpty);
        });
      });
    }

    test('sign ids are globally unique across packs', () {
      final allIds = <String>[];
      for (final pack in packRepository.packs) {
        allIds.addAll(pack.signs.map((s) => s.id));
      }
      expect(allIds.toSet().length, allIds.length);
    });
  });

  group('ASL pack migration', () {
    test('has all 43 signs, shipped status and authorCaptured provenance', () {
      expect(aslPack.language, SignLanguage.asl);
      expect(aslPack.status, PackStatus.shipped);
      expect(aslPack.signs.length, 43);
      for (final sign in aslPack.signs) {
        expect(
          sign.provenance.kind,
          ContentProvenance.authorCaptured,
          reason: '${sign.id} provenance',
        );
      }
    });

    test('sample migrated ids exist with asl_ prefix', () {
      final ids = aslPack.signs.map((s) => s.id).toSet();
      expect(ids, contains('asl_sign_a'));
      expect(ids, contains('asl_num_0'));
      expect(ids, contains('asl_phrase_hello'));
      expect(ids, contains('asl_phrase_friend'));
    });

    test('difficulty maps Beginner->1 and Intermediate->2', () {
      expect(packRepository.signById('asl_sign_a')!.difficulty, 1);
      expect(packRepository.signById('asl_sign_e')!.difficulty, 2);
    });

    test('cameraVerifiable: static single-hand true, movement false', () {
      final a = packRepository.signById('asl_sign_a')!;
      expect(a.cameraVerifiable, isTrue);
      expect(a.motion, isNull);

      final j = packRepository.signById('asl_sign_j')!;
      expect(j.cameraVerifiable, isFalse);
      expect(j.motion, isNotNull);

      final z = packRepository.signById('asl_sign_z')!;
      expect(z.cameraVerifiable, isFalse);
      expect(z.motion, isNotNull);

      final ten = packRepository.signById('asl_num_10')!;
      expect(ten.cameraVerifiable, isFalse);

      final hello = packRepository.signById('asl_phrase_hello')!;
      expect(hello.cameraVerifiable, isFalse);

      // Static single-hand hold, so camera-verifiable despite being a phrase.
      final ily = packRepository.signById('asl_phrase_ily')!;
      expect(ily.cameraVerifiable, isTrue);
      expect(ily.motion, isNull);
    });

    test('units have learn, practice and checkpoint lessons', () {
      for (final unit in aslPack.units) {
        final types = unit.lessons.map((l) => l.type).toSet();
        expect(
          types,
          containsAll(<LessonType>[
            LessonType.learn,
            LessonType.practice,
            LessonType.checkpoint,
          ]),
        );
      }
      expect(aslPack.quizQuestions.length, 8);
      expect(aslPack.units.length, 7);
    });

    test('sign categories survive migration', () {
      expect(
        packRepository.signById('asl_sign_a')!.category,
        SignCategory.alphabet,
      );
      expect(
        packRepository.signById('asl_num_0')!.category,
        SignCategory.numbers,
      );
      expect(
        packRepository.signById('asl_phrase_hello')!.category,
        SignCategory.greetings,
      );
      expect(
        packRepository.signById('asl_phrase_ily')!.category,
        SignCategory.emotions,
      );
      expect(
        packRepository.signById('asl_phrase_help')!.category,
        SignCategory.needs,
      );
    });
  });

  group('FSL pack honesty', () {
    test(
      'is experimental with prototype, non-verifiable placeholders only',
      () {
        expect(fslPack.language, SignLanguage.fsl);
        expect(fslPack.status, PackStatus.experimental);
        expect(fslPack.signs.length, inInclusiveRange(6, 8));
        for (final sign in fslPack.signs) {
          expect(
            sign.provenance.kind,
            ContentProvenance.prototype,
            reason: '${sign.id} must be prototype',
          );
          expect(sign.provenance.region, 'unspecified');
          expect(sign.cameraVerifiable, isFalse);
          expect(sign.description, contains('Prototype placeholder'));
          expect(sign.palmOrientation, contains('Prototype placeholder'));
          expect(sign.id, startsWith('fsl_'));
        }
      },
    );

    test('has one starter unit with learn/practice/checkpoint and quiz', () {
      expect(fslPack.units.length, 1);
      final types = fslPack.units.single.lessons.map((l) => l.type).toSet();
      expect(
        types,
        containsAll(<LessonType>[
          LessonType.learn,
          LessonType.practice,
          LessonType.checkpoint,
        ]),
      );
      expect(fslPack.quizQuestions.length, inInclusiveRange(2, 3));
      for (final q in fslPack.quizQuestions) {
        expect(q.explanation, contains('Prototype placeholder'));
      }
    });
  });
}
