import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../application/review_state.dart';
import '../../domain/review_session.dart';
import '../widgets/stage_layout.dart';

/// Pick the figures to review today, from the student's level and earlier
/// ones. How many comes from the session (each course can change it).
///
/// In by-level mode with more than one level, each level is a tab; the
/// student can mix levels, and the total is what counts.
class FigureSelectionView extends StatefulWidget {
  const FigureSelectionView({
    super.key,
    required this.stage,
    required this.busy,
    required this.onToggle,
    required this.onContinue,
  });

  final ReviewSelectingFigures stage;
  final bool busy;
  final ValueChanged<int> onToggle;
  final VoidCallback onContinue;

  @override
  State<FigureSelectionView> createState() => _FigureSelectionViewState();
}

class _FigureSelectionViewState extends State<FigureSelectionView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    final required = stage.requiredCount;
    final groups = stage.groups;
    final showsTabs = stage.showsTabs;
    final tab = _tab.clamp(0, groups.isEmpty ? 0 : groups.length - 1);
    final visible = showsTabs ? groups[tab].figures : stage.options;
    final chosen = stage.selectedIds.length;

    return StageLayout(
      padding: const EdgeInsets.only(bottom: 24),
      dock: ActionDock(
        solid: true,
        children: [
          if (required > 0) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$chosen/$required elegidas',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: CubaniaColors.text,
                    ),
                  ),
                ),
                for (var index = 0; index < required; index++) ...[
                  if (index > 0) const SizedBox(width: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 22,
                    height: 4,
                    decoration: BoxDecoration(
                      color: index < chosen
                          ? CubaniaColors.gold
                          : CubaniaColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
          ],
          FilledButton(
            onPressed: widget.busy || !stage.canContinue
                ? null
                : widget.onContinue,
            child: Text(
              widget.busy
                  ? 'Cargando…'
                  : stage.options.isEmpty
                  ? 'Seguir a la música'
                  : 'Repasar estas figuras',
            ),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                stage.options.isEmpty
                    ? 'Sin figuras por ahora'
                    : required == 1
                    ? 'Elige 1 figura'
                    : 'Elige $required figuras',
                style: CubaniaText.display(36),
              ),
              const SizedBox(height: 6),
              Text(
                stage.options.isEmpty
                    ? 'Todavía no hay figuras cargadas para tu nivel. Puedes '
                          'seguir con la música.'
                    : showsTabs
                    ? 'Mezcla niveles si quieres: lo que cuenta es el total.'
                    : 'Figuras de tu nivel y de niveles anteriores. Elige las '
                          'que quieras repasar hoy.',
                style: CubaniaText.muted,
              ),
            ],
          ),
        ),
        if (showsTabs)
          _LevelTabs(
            groups: groups,
            selected: tab,
            currentLevelId: stage.currentLevelId,
            selectedIds: stage.selectedIds,
            onSelected: (index) => setState(() => _tab = index),
          )
        else
          const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _FigureGrid(
            children: [
              for (final figure in visible)
                _FigureCard(
                  figure: figure,
                  selected: stage.selectedIds.contains(figure.id),
                  // The tabs already say the level.
                  fromEarlierLevel:
                      !showsTabs && figure.levelId != stage.currentLevelId,
                  onTap: widget.busy ? null : () => widget.onToggle(figure.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Two cards per row; both cards of a row take the height of the taller one.
class _FigureGrid extends StatelessWidget {
  const _FigureGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < children.length; index += 2) ...[
          if (index > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: children[index]),
                const SizedBox(width: 10),
                Expanded(
                  child: index + 1 < children.length
                      ? children[index + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One pill per level, scrolling sideways: "Tu nivel" marks the student's,
/// and a count shows how many of its figures are chosen.
class _LevelTabs extends StatelessWidget {
  const _LevelTabs({
    required this.groups,
    required this.selected,
    required this.currentLevelId,
    required this.selectedIds,
    required this.onSelected,
  });

  final List<FigureGroup> groups;
  final int selected;
  final int currentLevelId;
  final List<int> selectedIds;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          for (var index = 0; index < groups.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            _tab(groups[index], index == selected, () => onSelected(index)),
          ],
        ],
      ),
    );
  }

  Widget _tab(FigureGroup group, bool isOn, VoidCallback onTap) {
    final chosen = group.figures
        .where((figure) => selectedIds.contains(figure.id))
        .length;

    return Semantics(
      button: true,
      selected: isOn,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: isOn ? CubaniaColors.goldSoft : CubaniaColors.surface,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(
              color: isOn
                  ? CubaniaColors.gold.withValues(alpha: 0.7)
                  : CubaniaColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                group.levelName ?? 'Nivel',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isOn ? CubaniaColors.gold : CubaniaColors.textMuted,
                ),
              ),
              if (group.levelId == currentLevelId) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: CubaniaColors.gold,
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                  child: const Text(
                    'TU NIVEL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: CubaniaColors.onGold,
                    ),
                  ),
                ),
              ],
              if (chosen > 0) ...[
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isOn
                        ? CubaniaColors.gold
                        : CubaniaColors.surfaceHigh,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$chosen',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isOn ? CubaniaColors.onGold : CubaniaColors.text,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FigureCard extends StatelessWidget {
  const _FigureCard({
    required this.figure,
    required this.selected,
    required this.fromEarlierLevel,
    required this.onTap,
  });

  final ReviewFigure figure;
  final bool selected;
  final bool fromEarlierLevel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final levelName = figure.levelName;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? CubaniaColors.goldTint : CubaniaColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(
            color: selected ? CubaniaColors.gold : CubaniaColors.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 36, 14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fromEarlierLevel && levelName != null) ...[
                        Text(
                          'De $levelName',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: CubaniaColors.gold,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        figure.name,
                        style: CubaniaText.display(21).copyWith(height: 1),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: selected ? 1 : 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: CubaniaColors.gold,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: CubaniaColors.onGold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
