import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../application/review_state.dart';
import '../../domain/review_quiz.dart';
import '../widgets/stage_layout.dart';

/// One quiz question. After answering, the correct option turns green and a
/// wrong pick turns red; the feedback and the button stay at the bottom.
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
    final question = stage.question;
    final result = stage.result;
    final options = question.options;

    return StageLayout(
      dock: result == null
          ? null
          : ActionDock(
              solid: true,
              children: [
                _Feedback(isCorrect: result.isCorrect),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: busy ? null : onContinue,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        busy
                            ? 'Cargando…'
                            : stage.isLastQuestion
                            ? 'Ir a las figuras'
                            : 'Siguiente pregunta',
                      ),
                      if (!busy) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ],
                  ),
                ),
              ],
            ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              (question.type == QuizQuestionType.funFact
                      ? 'Dato curioso'
                      : 'Figura')
                  .toUpperCase(),
              style: CubaniaText.eyebrow,
            ),
            Text(
              'Pregunta ${stage.questionNumber} de ${stage.quizMax}',
              style: CubaniaText.muted,
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SegmentBar(total: stage.quizMax, filled: stage.questionNumber),
        const SizedBox(height: 20),
        Text(
          question.prompt,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            height: 1.25,
            letterSpacing: -0.24,
          ),
        ),
        const SizedBox(height: 18),
        for (var index = 0; index < options.length; index++) ...[
          _OptionButton(
            letter: String.fromCharCode(65 + index),
            option: options[index],
            look: _lookFor(options[index]),
            onPressed: busy || result != null
                ? null
                : () => onAnswer(options[index].id),
          ),
          const SizedBox(height: 10),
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

/// One segment per question; the ones up to the current are gold.
class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.total, required this.filled});

  final int total;
  final int filled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < total; index++) ...[
          if (index > 0) const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: index < filled
                    ? CubaniaColors.gold
                    : CubaniaColors.surfaceHigh,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.isCorrect});

  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    final color = isCorrect ? CubaniaColors.ok : CubaniaColors.error;

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCorrect ? CubaniaColors.okSoft : CubaniaColors.errorSoft,
          ),
          alignment: Alignment.center,
          child: Icon(
            isCorrect ? Icons.check_rounded : Icons.close_rounded,
            size: 22,
            color: color,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCorrect ? '¡Correcto!' : 'Casi',
                style: CubaniaText.display(25, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                isCorrect
                    ? 'Sigue así, vas muy bien.'
                    : 'La respuesta correcta está en verde.',
                style: CubaniaText.rowSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _OptionLook { idle, pending, correct, incorrect, dimmed }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.letter,
    required this.option,
    required this.look,
    required this.onPressed,
  });

  final String letter;
  final QuizOption option;
  final _OptionLook look;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final (
      background,
      border,
      textColor,
      badgeColor,
      badgeText,
    ) = switch (look) {
      _OptionLook.idle => (
        CubaniaColors.surface,
        CubaniaColors.line,
        CubaniaColors.text,
        CubaniaColors.surfaceHigh,
        CubaniaColors.textMuted,
      ),
      _OptionLook.pending => (
        CubaniaColors.goldTint,
        CubaniaColors.gold,
        CubaniaColors.text,
        CubaniaColors.gold,
        CubaniaColors.onGold,
      ),
      _OptionLook.correct => (
        CubaniaColors.okSoft,
        CubaniaColors.ok,
        CubaniaColors.text,
        CubaniaColors.ok,
        CubaniaColors.onOk,
      ),
      _OptionLook.incorrect => (
        CubaniaColors.errorSoft,
        CubaniaColors.error,
        CubaniaColors.text,
        CubaniaColors.error,
        CubaniaColors.ink,
      ),
      _OptionLook.dimmed => (
        CubaniaColors.surface,
        CubaniaColors.line,
        CubaniaColors.textMuted,
        CubaniaColors.surfaceHigh,
        CubaniaColors.textDim,
      ),
    };
    final emphasized =
        look == _OptionLook.correct ||
        look == _OptionLook.incorrect ||
        look == _OptionLook.pending;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: CubaniaRadius.control,
          side: BorderSide(color: border, width: emphasized ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                    ),
                    alignment: Alignment.center,
                    child: switch (look) {
                      _OptionLook.correct => Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: badgeText,
                      ),
                      _OptionLook.incorrect => Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: badgeText,
                      ),
                      _ => Text(
                        letter,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: badgeText,
                        ),
                      ),
                    },
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      option.description,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
