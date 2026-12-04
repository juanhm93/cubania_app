import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The area pinned to the bottom of a screen, in the thumb's reach, that holds
/// the screen's main action.
///
/// [solid] sits on a card-colored panel (for feedback plus a button); the
/// default fades the content into the background.
class ActionDock extends StatelessWidget {
  const ActionDock({super.key, required this.children, this.solid = false});

  final List<Widget> children;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );

    if (solid) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          color: CubaniaColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: CubaniaColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: content,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: content,
    );
  }
}

/// A 40-pixel rounded square with a gold icon, at the start of a row.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CubaniaColors.surfaceHigh,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size / 2, color: CubaniaColors.gold),
    );
  }
}

/// A large icon on a soft gold square, at the top of a sheet or a message.
class FeatureIcon extends StatelessWidget {
  const FeatureIcon({
    super.key,
    required this.icon,
    this.color = CubaniaColors.gold,
    this.background = CubaniaColors.goldSoft,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 28, color: color),
    );
  }
}

/// The student's level, in the logo's purple: one of the two places it shows.
class LevelChip extends StatelessWidget {
  const LevelChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: CubaniaColors.uva.withValues(alpha: 0.2),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(color: const Color(0x73965AC8)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: CubaniaColors.uvaLight,
        ),
      ),
    );
  }
}

/// The student's initial in a purple circle: the other place it shows.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CubaniaColors.uva,
        boxShadow: [
          const BoxShadow(color: CubaniaColors.ink, spreadRadius: 2),
          BoxShadow(
            color: CubaniaColors.uva.withValues(alpha: 0.6),
            spreadRadius: 3.5,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: CubaniaColors.text,
        ),
      ),
    );
  }
}

/// A small error box above the content.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CubaniaColors.errorSoft,
        borderRadius: CubaniaRadius.control,
        border: Border.all(color: CubaniaColors.error.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: CubaniaColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: CubaniaColors.text, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// A spinner sized to sit inside a button.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 22,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: CubaniaColors.textMuted,
      ),
    );
  }
}

/// Asks something in a bottom sheet, the phone's version of a dialog.
///
/// Returns true for [confirmLabel], false for [cancelLabel], and null when the
/// student closes the sheet another way.
Future<bool?> showConfirmSheet({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  IconData icon = Icons.help_outline_rounded,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerLeft,
              child: FeatureIcon(icon: icon),
            ),
            const SizedBox(height: 14),
            Text(title, style: CubaniaText.display(36)),
            const SizedBox(height: 8),
            Text(message, style: CubaniaText.lead),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
            if (cancelLabel != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(cancelLabel),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// The grey bar at the top of a bottom sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: const BoxDecoration(
          color: Color(0xFF3D3844),
          borderRadius: BorderRadius.all(Radius.circular(2)),
        ),
      ),
    );
  }
}
