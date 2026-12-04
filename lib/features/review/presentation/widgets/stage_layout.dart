import 'package:flutter/material.dart';

/// The body of a review screen: the content scrolls, and the [dock] with the
/// main action stays pinned to the bottom, in the thumb's reach.
class StageLayout extends StatelessWidget {
  const StageLayout({
    super.key,
    required this.children,
    this.dock,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
  });

  final List<Widget> children;
  final Widget? dock;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        ?dock,
      ],
    );
  }
}
