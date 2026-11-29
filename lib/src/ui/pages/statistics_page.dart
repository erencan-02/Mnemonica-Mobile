import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/positions.dart';
import '../../game/stats.dart';
import '../../state/store.dart';
import '../cards.dart';
import 'page_layout.dart';

/// Accuracy and answer time per position of the current deck, from every mode.
class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key});

  Future<void> _reset(BuildContext context) async {
    final store = StoreScope.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset statistics?'),
        content: Text('Delete all statistics for ${store.stack.name}? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) store.resetDeckStats();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final deck = store.deckStats;
    final total = totals(deck);
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold);

    return StudyPage(
      description:
          '${store.stack.name}: how well you know each position, from every game mode. Change the deck in the settings.',
      builder: (context, width) => Column(
        spacing: 16,
        children: [
          if (total.attempts == 0)
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No answers yet for ${store.stack.name}. Play any mode, and your results show up here.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _Figure('${total.attempts}', total.attempts == 1 ? 'answer' : 'answers'),
                _Figure(percent(total.accuracy), 'right'),
                _Figure(percent(total.scoreShare), 'score (hints cost part of a point)'),
                _Figure('${total.hinted}', total.hinted == 1 ? 'answer with hints' : 'answers with hints'),
                _Figure(formatDuration(total.averageMs), 'average time'),
                _Figure('${deck.length} / $stackSize', 'positions practised'),
              ],
            ),
            Text('Weakest cards', style: heading),
            CardGrid(
              positions: weakest(deck),
              gap: 10,
              builder: (p) => LabeledCard(position: p, width: fitWidth(width, 4, gap: 10, max: 90)),
            ),
          ],
          Text('All positions', style: heading),
          const _Legend(),
          CardGrid(
            positions: allPositions,
            gap: 8,
            builder: (p) => _HeatCell(position: p, tally: deck[p], width: fitWidth(width, 4, gap: 8, max: 130)),
          ),
          if (total.attempts > 0)
            OutlinedButton(
              onPressed: () => _reset(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error),
              ),
              child: Text('Reset statistics for ${store.stack.name}'),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 104,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Score 0%', style: small),
        Container(
          width: 80,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(colors: [heatColor(0), heatColor(0.5), heatColor(1)]),
          ),
        ),
        Text('100%', style: small),
        Container(width: 10, height: 10, color: Theme.of(context).colorScheme.outlineVariant),
        Text('not practised', style: small),
      ],
    );
  }
}

/// One position of the heat map: its card, framed in the colour of its score (hints count against it).
class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.position, required this.tally, required this.width});

  final int position;
  final Tally? tally;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tally = this.tally;
    final color = tally == null ? theme.colorScheme.outlineVariant : heatColor(tally.scoreShare);
    final details = tally == null
        ? 'not practised yet'
        : '${tally.correct} of ${tally.attempts} right${tally.hinted > 0 ? ' (${tally.hinted} with hints)' : ''}, '
              '${formatDuration(tally.averageMs)} on average';
    final small = theme.textTheme.labelSmall;
    return Tooltip(
      message: 'Position $position: $details',
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 3),
          borderRadius: BorderRadius.circular(8),
          color: tally == null ? null : color.withValues(alpha: 0.1),
        ),
        child: Column(
          spacing: 2,
          children: [
            Text('$position', style: small?.copyWith(fontWeight: FontWeight.bold)),
            PlayingCard(position: position, width: width - 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tally == null ? '–' : '${percent(tally.scoreShare)} · ${formatDuration(tally.averageMs)}',
                style: small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
