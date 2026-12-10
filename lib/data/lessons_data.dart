import 'package:flutter/material.dart';
import '../models/lesson_category.dart';
import '../models/quiz_question.dart';

class LessonsData {
  static const List<LessonModule> modules = [
    LessonModule(
      id: 'module_alphabet_1',
      title: 'Alphabet: Fundamentals',
      subtitle: 'Letters A, B, C, D, E, F',
      icon: Icons.sort_by_alpha_rounded,
      themeColor: Color(0xFF0D9488),
      signIds: ['sign_a', 'sign_b', 'sign_c', 'sign_d', 'sign_e', 'sign_f'],
      estimatedMinutes: 5,
      xpReward: 60,
    ),
    LessonModule(
      id: 'module_alphabet_2',
      title: 'Alphabet: Explorers',
      subtitle: 'Letters G, H, I, J, K, L',
      icon: Icons.abc_rounded,
      themeColor: Color(0xFF6366F1),
      signIds: ['sign_g', 'sign_h', 'sign_i', 'sign_j', 'sign_k', 'sign_l'],
      estimatedMinutes: 5,
      xpReward: 60,
    ),
    LessonModule(
      id: 'module_alphabet_3',
      title: 'Alphabet: Builders',
      subtitle: 'Letters M, N, O, P, Q, R',
      icon: Icons.text_fields_rounded,
      themeColor: Color(0xFFF59E0B),
      signIds: ['sign_m', 'sign_n', 'sign_o', 'sign_p', 'sign_q', 'sign_r'],
      estimatedMinutes: 6,
      xpReward: 60,
    ),
    LessonModule(
      id: 'module_alphabet_4',
      title: 'Alphabet: Finishers',
      subtitle: 'Letters S, T, U, V, W, X, Y, Z',
      icon: Icons.spellcheck_rounded,
      themeColor: Color(0xFFEC4899),
      signIds: ['sign_s', 'sign_t', 'sign_u', 'sign_v', 'sign_w', 'sign_x', 'sign_y', 'sign_z'],
      estimatedMinutes: 7,
      xpReward: 80,
    ),
    LessonModule(
      id: 'module_numbers',
      title: 'Counting & Numbers',
      subtitle: 'Numbers 0 through 10',
      icon: Icons.pin_rounded,
      themeColor: Color(0xFF10B981),
      signIds: ['num_0', 'num_1', 'num_2', 'num_3', 'num_4', 'num_5', 'num_10'],
      estimatedMinutes: 4,
      xpReward: 50,
    ),
    LessonModule(
      id: 'module_greetings',
      title: 'Essential Polite Signs',
      subtitle: 'Hello, Thank You, Please, Sorry',
      icon: Icons.waving_hand_rounded,
      themeColor: Color(0xFF8B5CF6),
      signIds: ['phrase_hello', 'phrase_thank_you', 'phrase_please', 'phrase_sorry'],
      estimatedMinutes: 5,
      xpReward: 70,
    ),
    LessonModule(
      id: 'module_phrases',
      title: 'Everyday Connection',
      subtitle: 'Yes, No, I Love You, Help, Friend, Water',
      icon: Icons.favorite_rounded,
      themeColor: Color(0xFFF43F5E),
      signIds: ['phrase_yes', 'phrase_no', 'phrase_ily', 'phrase_help', 'phrase_water', 'phrase_friend'],
      estimatedMinutes: 6,
      xpReward: 75,
    ),
  ];

  static List<QuizQuestion> generateQuizQuestions() {
    return const [
      QuizQuestion(
        id: 'q1',
        signId: 'sign_a',
        prompt: 'Which sign is formed by making a fist with the thumb resting straight along the side of the index finger?',
        options: ['Letter A', 'Letter S', 'Letter E', 'Letter T'],
        correctIndex: 0,
        explanation: 'Letter A has the thumb straight against the side, whereas S crosses in front and T pokes between knuckles.',
      ),
      QuizQuestion(
        id: 'q2',
        signId: 'phrase_thank_you',
        prompt: 'How do you correctly sign "Thank You"?',
        options: [
          'Rub your hand in a circle on your chest',
          'Touch fingertips to chin/lips and move outward toward person',
          'Wave hand side to side near forehead',
          'Make a thumbs up and lift upward',
        ],
        correctIndex: 1,
        explanation: 'Touching your chin/lips and extending your flat hand forward expresses heartfelt gratitude.',
      ),
      QuizQuestion(
        id: 'q3',
        signId: 'phrase_ily',
        prompt: 'What fingers are extended in the universal "I Love You" sign?',
        options: [
          'Index finger only',
          'Thumb, Index finger, and Pinky finger',
          'Index and Middle fingers in a V',
          'Thumb and Pinky only',
        ],
        correctIndex: 1,
        explanation: 'The sign combines the letters I (pinky), L (thumb + index), and Y (thumb + pinky).',
      ),
      QuizQuestion(
        id: 'q4',
        signId: 'sign_c',
        prompt: 'Which letter resembles holding a cylindrical cup or soda can in your hand?',
        options: ['Letter O', 'Letter G', 'Letter C', 'Letter L'],
        correctIndex: 2,
        explanation: 'Letter C curves all four fingers and thumb into a clear C shape.',
      ),
      QuizQuestion(
        id: 'q5',
        signId: 'num_3',
        prompt: 'In manual sign language counting, which fingers make the number 3?',
        options: [
          'Index, Middle, and Ring fingers',
          'Thumb, Index, and Middle fingers',
          'Middle, Ring, and Pinky fingers',
          'Thumb, Index, and Pinky fingers',
        ],
        correctIndex: 1,
        explanation: 'Number 3 uses Thumb, Index, and Middle fingers (to avoid confusing with letter W).',
      ),
      QuizQuestion(
        id: 'q6',
        signId: 'sign_s',
        prompt: 'How is the letter S distinguished from the letter A?',
        options: [
          'In S, the thumb wraps horizontally across the curled fingers',
          'In S, the pinky sticks up',
          'In S, the palm faces inward',
          'In S, the fingers are spread open',
        ],
        correctIndex: 0,
        explanation: 'Letter A has the thumb alongside the index finger, while Letter S wraps across the front of all fingers.',
      ),
      QuizQuestion(
        id: 'q7',
        signId: 'phrase_please',
        prompt: 'Which sign is performed by rubbing your flat hand in a circle on your chest?',
        options: ['Sorry', 'Please', 'Help', 'Friend'],
        correctIndex: 1,
        explanation: 'Rubbing a flat open hand over your heart/chest means "Please". (Rubbing a fist means "Sorry").',
      ),
      QuizQuestion(
        id: 'q8',
        signId: 'sign_l',
        prompt: 'How do you form the letter L?',
        options: [
          'Point index finger up and extend thumb out to side at a 90° angle',
          'Cross index and middle fingers',
          'Make a peace sign',
          'Extend pinky finger only',
        ],
        correctIndex: 0,
        explanation: 'The index finger and thumb form a perpendicular L shape.',
      ),
    ];
  }
}

