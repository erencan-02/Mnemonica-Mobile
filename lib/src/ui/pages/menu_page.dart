/// The practice menu: one square tile per mode, sized so that all of them fit on the screen.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/positions.dart';
import '../../game/modes.dart';
import '../../state/store.dart';
import '../cards.dart';
import '../quiz/prompt.dart';
import 'play_page.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final modes = menuModes;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth - 2 * _gap, height = constraints.maxHeight - 2 * _gap;
          // The column count giving the largest squares that all fit (2 to 4 columns).
          double side(int columns) {
            final rows = (modes.length / columns).ceil();
            return min((width - (columns - 1) * _gap) / columns, (height - (rows - 1) * _gap) / rows);
          }

          final columns = [2, 3, 4].reduce((best, c) => side(c) > side(best) ? c : best);
          final tile = min(side(columns), 340.0);
          // Too small to read: two columns and scrolling instead.
          final scroll = tile < 130;
          final size = scroll ? (width - _gap) / 2 : tile;
          final grid = Wrap(
            spacing: _gap,
            runSpacing: _gap,
            alignment: WrapAlignment.center,
            children: [
              for (final mode in modes)
                SizedBox.square(
                  dimension: size,
                  child: _ModeTile(mode: mode, side: size),
                ),
            ],
          );
          return scroll
              ? SingleChildScrollView(padding: const EdgeInsets.all(_gap), child: grid)
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(_gap),
                    child: SizedBox(width: columns * size + (columns - 1) * _gap, child: grid),
                  ),
                );
        },
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.mode, required this.side});

  final GameMode mode;
  final double side;

  void _play(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayPage(mode: mode)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = StoreScope.of(context);
    final showDescription = side >= 200;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _play(context),
        child: Semantics(
          hint: mode.description,
          child: Padding(
            padding: EdgeInsets.all(side * 0.06),
            child: Column(
              spacing: side * 0.04,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    mode.title,
                    maxLines: 1,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    child: _Preview(mode: mode, round: store.round),
                  ),
                ),
                if (showDescription)
                  Text(
                    mode.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: max(28, side * 0.14),
                  child: FilledButton(
                    onPressed: () => _play(context),
                    style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text('Play'),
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

/// A sample question of the mode, as its picture.
class _Preview extends StatelessWidget {
  const _Preview({required this.mode, required this.round});

  final GameMode mode;
  final Round round;

  @override
  Widget build(BuildContext context) {
    // A fixed question, so the picture stays the same.
    final targets = questionTargets(mode, round.range, round.stack);
    if (targets.isEmpty) return const SizedBox.square(dimension: 10);
    final question = makeQuestion(mode, targets[min(10, targets.length - 1)], round, Random(4));
    final sizes = QuizSizes(260);
    if (mode.prompt == PromptKind.none) {
      // Modes without a prompt show a row of the cards they are played with.
      final row = question.context.take(gridColumns).toList();
      return CardGrid(
        positions: row,
        gap: 10,
        builder: (p) => PlayingCard(position: displayedAt(mode, p, question), width: sizes.rowCard),
      );
    }
    return PromptView(mode: mode, question: question, revealed: false, sizes: sizes);
  }
}
