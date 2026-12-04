import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// `m:ss`, for the session clock.
String formatTimer(int seconds) {
  final safeSeconds = max(0, seconds);
  final minutes = safeSeconds ~/ 60;
  final rest = (safeSeconds % 60).toString().padLeft(2, '0');

  return '$minutes:$rest';
}

/// Circular countdown to [deadline]: the ring empties as the time runs out and
/// turns red during the last minute.
///
/// It only draws the time; the controller decides when the session expired.
class TimerRing extends StatefulWidget {
  const TimerRing({
    super.key,
    required this.deadline,
    required this.totalSeconds,
  });

  final DateTime deadline;
  final int totalSeconds;

  @override
  State<TimerRing> createState() => _TimerRingState();
}

class _TimerRingState extends State<TimerRing> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = max(
      0,
      (widget.deadline.difference(DateTime.now()).inMilliseconds / 1000)
          .round(),
    );
    final progress = widget.totalSeconds > 0
        ? (remaining / widget.totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final color = remaining <= 60 ? CubaniaColors.error : CubaniaColors.gold;

    return Semantics(
      label: 'Tiempo restante',
      value: formatTimer(remaining),
      child: SizedBox.square(
        dimension: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 3,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: CubaniaColors.line,
              ),
            ),
            Text(
              formatTimer(remaining),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: remaining <= 60 ? color : CubaniaColors.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
