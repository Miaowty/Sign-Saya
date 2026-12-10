enum QuestionType {
  identifySign, // Show description/hand shape clues, identify the sign title
  identifyHandShape, // Show sign title, identify the correct hand configuration
}

class QuizQuestion {
  final String id;
  final String signId;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final QuestionType type;

  const QuizQuestion({
    required this.id,
    required this.signId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.type = QuestionType.identifySign,
  });
}

