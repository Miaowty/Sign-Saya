enum SignCategory {
  alphabet,
  numbers,
  greetings,
  phrases,
  emotions,
  needs,
}

class SignItem {
  final String id;
  final String title;
  final String symbol; // Letter or short badge (e.g. 'A', '7', '👋', '❤️')
  final SignCategory category;
  final String description;
  final List<String> fingerSteps;
  final String palmOrientation;
  final String tips;
  final String funFact;
  final String difficulty; // 'Beginner', 'Intermediate', 'Advanced'
  final String? emojiFallback;

  const SignItem({
    required this.id,
    required this.title,
    required this.symbol,
    required this.category,
    required this.description,
    required this.fingerSteps,
    required this.palmOrientation,
    required this.tips,
    required this.funFact,
    this.difficulty = 'Beginner',
    this.emojiFallback,
  });

  String get categoryDisplayName {
    switch (category) {
      case SignCategory.alphabet:
        return 'Alphabet';
      case SignCategory.numbers:
        return 'Numbers';
      case SignCategory.greetings:
        return 'Greetings';
      case SignCategory.phrases:
        return 'Everyday Phrases';
      case SignCategory.emotions:
        return 'Feelings & Emotions';
      case SignCategory.needs:
        return 'Daily Needs';
    }
  }
}

