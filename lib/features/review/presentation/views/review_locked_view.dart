import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/review_today.dart';
import '../widgets/streak_card.dart';

/// Today's review was already used: the streak plus a countdown to the next
/// local day, when the screen asks the server again.
class ReviewLockedView extends StatefulWidget {
  const ReviewLockedView({
    super.key,
    required this.streak,
    required this.onUnlocked,
  });

  final ReviewStreak? streak;
  final VoidCallback onUnlocked;

  @override
  State<ReviewLockedView> createState() => _ReviewLockedViewState();
}

class _ReviewLockedViewState extends State<ReviewLockedView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.streak != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {});
        if (_secondsLeft == 0) {
          timer.cancel();
          widget.onUnlocked();
        }
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _secondsLeft {
    final opensAt = widget.streak?.nextDayStartsAt;
    if (opensAt == null) return 0;

    return max(0, opensAt.difference(DateTime.now()).inSeconds);
  }

  static String _formatCountdown(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    return [
      hours,
      minutes,
      seconds,
    ].map((part) => part.toString().padLeft(2, '0')).join(':');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ya repasaste hoy',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text('Tu próximo repaso se abre en', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 8),
        Text(
          _formatCountdown(_secondsLeft),
          style: theme.textTheme.displaySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Vuelve mañana para no perder la racha.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        StreakCard(streak: widget.streak),
      ],
    );
  }
}
