import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/review_state.dart';
import '../../domain/review_quiz.dart';

/// One quiz question. After answering, the correct option turns green and a
/// wrong pick turns red.
class QuizView extends StatelessWidget {
  const QuizView({
    super.key,
    required this.stage,
    required this.busy,
    required this.onAnswer,
    required this.onContinue,
  });

  final ReviewAnsweringQuiz stage;
  final bool busy;
  final ValueChanged<int> onAnswer;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = stage.question;
    final result = stage.result;
    final mutedStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              question.type == QuizQuestionType.funFact
                  ? 'Dato curioso'
                  : 'Figura',
              style: mutedStyle,
            ),
            Text(
              'Pregunta ${stage.questionNumber} de ${stage.quizMax}',
              style: mutedStyle,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(4)),
          child: LinearProgressIndicator(
            value: stage.quizMax > 0 ? stage.answeredCount / stage.quizMax : 0,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          question.prompt,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        for (final option in question.options) ...[
          _OptionButton(
            option: option,
            look: _lookFor(option),
            onPressed: busy || result != null
                ? null
                : () => onAnswer(option.id),
          ),
          const SizedBox(height: 12),
        ],
        if (result != null) ...[
          const SizedBox(height: 8),
          Text(
            result.isCorrect
                ? '¡Correcto!'
                : 'Casi. La respuesta correcta está en verde.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: result.isCorrect
                  ? CubaniaColors.verde
                  : theme.colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : onContinue,
            child: Text(
              busy
                  ? 'Cargando…'
                  : stage.isLastQuestion
                  ? 'Ir a las figuras'
                  : 'Siguiente pregunta',
            ),
          ),
        ],
      ],
    );
  }

  _OptionLook _lookFor(QuizOption option) {
    final result = stage.result;
    final selected = option.id == stage.selectedOptionId;

    if (result == null) {
      return selected ? _OptionLook.pending : _OptionLook.idle;
    }
    if (option.id == result.correctOptionId) return _OptionLook.correct;
    if (selected && !result.isCorrect) return _OptionLook.incorrect;
    return _OptionLook.dimmed;
  }
}

enum _OptionLook { idle, pending, correct, incorrect, dimmed }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.look,
    required this.onPressed,
  });

  final QuizOption option;
  final _OptionLook look;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final (background, foreground, border) = switch (look) {
      _OptionLook.idle => (
        Colors.transparent,
        colorScheme.onSurface,
        colorScheme.outlineVariant,
      ),
      _OptionLook.pending => (
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
        colorScheme.primary,
      ),
      _OptionLook.correct => (
        CubaniaColors.verde,
        Colors.white,
        CubaniaColors.verde,
      ),
      _OptionLook.incorrect => (
        colorScheme.error,
        colorScheme.onError,
        colorScheme.error,
      ),
      _OptionLook.dimmed => (
        Colors.transparent,
        colorScheme.onSurface.withValues(alpha: 0.4),
        colorScheme.outlineVariant.withValues(alpha: 0.4),
      ),
    };

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        // Answered options are disabled but keep their colors.
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
        side: BorderSide(color: border, width: 2),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      child: Text(option.description),
    );
  }
}
