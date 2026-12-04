/// A quiz question as the student sees it: the correct option is not revealed.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.type,
    required this.prompt,
    required this.options,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final options = json['options'] as List<dynamic>;

    return QuizQuestion(
      id: json['id'] as int,
      type: QuizQuestionType.fromApi(json['type'] as String),
      prompt: json['prompt'] as String,
      options: [
        for (final option in options)
          QuizOption.fromJson(option as Map<String, dynamic>),
      ],
    );
  }

  final int id;
  final QuizQuestionType type;
  final String prompt;
  final List<QuizOption> options;
}

enum QuizQuestionType {
  figure('figure'),
  funFact('fun_fact');

  const QuizQuestionType(this.apiValue);

  final String apiValue;

  /// Unknown types show as a figure question: the type only picks a label.
  static QuizQuestionType fromApi(String value) {
    return values.firstWhere(
      (type) => type.apiValue == value,
      orElse: () => QuizQuestionType.figure,
    );
  }
}

class QuizOption {
  const QuizOption({required this.id, required this.description});

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      id: json['id'] as int,
      description: json['description'] as String,
    );
  }

  final int id;
  final String description;
}

/// What the server says after the student answers a question.
class QuizAnswerResult {
  const QuizAnswerResult({
    required this.isCorrect,
    required this.answeredCount,
    required this.quizMax,
    this.correctOptionId,
  });

  factory QuizAnswerResult.fromJson(Map<String, dynamic> json) {
    return QuizAnswerResult(
      isCorrect: json['is_correct'] as bool,
      correctOptionId: json['correct_option_id'] as int?,
      answeredCount: json['answered_count'] as int,
      quizMax: json['quiz_max'] as int,
    );
  }

  final bool isCorrect;
  final int? correctOptionId;

  /// Questions answered in the session, counting this one.
  final int answeredCount;
  final int quizMax;
}
