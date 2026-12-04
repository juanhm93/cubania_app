import 'package:flutter/material.dart';

import '../../application/review_state.dart';
import '../../domain/review_session.dart';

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
    final theme = Theme.of(context);
    final stage = widget.stage;
    final required = stage.requiredCount;
    final groups = stage.groups;
    final showsTabs = stage.showsTabs;
    final tab = _tab.clamp(0, groups.isEmpty ? 0 : groups.length - 1);
    final visible = showsTabs ? groups[tab].figures : stage.options;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          stage.options.isEmpty
              ? 'Sin figuras por ahora'
              : required == 1
              ? 'Elige 1 figura'
              : 'Elige $required figuras',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          stage.options.isEmpty
              ? 'Todavía no hay figuras cargadas para tu nivel. Puedes seguir '
                    'con la música.'
              : showsTabs
              ? 'Cada pestaña es un nivel. Enfócate en uno o combina figuras '
                    'de varios: el total es lo que cuenta.'
              : 'Estas son figuras de tu nivel y de niveles anteriores. Elige '
                    'las que quieras repasar hoy.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        if (showsTabs) ...[
          _LevelTabs(
            groups: groups,
            selected: tab,
            currentLevelId: stage.currentLevelId,
            selectedIds: stage.selectedIds,
            onSelected: (index) => setState(() => _tab = index),
          ),
          const SizedBox(height: 16),
        ],
        for (final figure in visible) ...[
          _FigureCard(
            figure: figure,
            selected: stage.selectedIds.contains(figure.id),
            // The tabs already say the level.
            fromEarlierLevel:
                !showsTabs && figure.levelId != stage.currentLevelId,
            onTap: widget.busy ? null : () => widget.onToggle(figure.id),
          ),
          const SizedBox(height: 12),
        ],
        if (required > 0)
          Text(
            '${stage.selectedIds.length}/$required elegidas',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 12),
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
    );
  }
}

/// One chip per level: "Tu nivel" marks the student's, and each shows how
/// many of its figures are chosen.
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var index = 0; index < groups.length; index++)
          ChoiceChip(
            selected: index == selected,
            onSelected: (_) => onSelected(index),
            label: Text(_labelFor(groups[index])),
          ),
      ],
    );
  }

  String _labelFor(FigureGroup group) {
    final name = group.levelName ?? 'Nivel';
    final mine = group.levelId == currentLevelId ? ' · Tu nivel' : '';
    final chosen = group.figures
        .where((figure) => selectedIds.contains(figure.id))
        .length;

    return chosen == 0 ? '$name$mine' : '$name$mine ($chosen)';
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final levelName = figure.levelName;

    return Card(
      margin: EdgeInsets.zero,
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fromEarlierLevel && levelName != null) ...[
                        Text(
                          'De $levelName',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        figure.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (figure.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          figure.description!,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
