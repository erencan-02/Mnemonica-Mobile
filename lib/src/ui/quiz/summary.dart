/// The end of a round: the headline result, play again, and the cards to review.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../game/modes.dart';
import '../../game/quiz.dart';
import '../../game/settings.dart';
import '../../state/store.dart';
import '../cards.dart';
import 'prompt.dart';
import 'quiz_view.dart';

class Summary extends StatelessWidget {
  const Summary({
    super.key,
    required this.mode,
    required this.round,
    required this.style,
    required this.total,
    required this.results,
    required this.onRestart,
  });

  final GameMode mode;
  final Round round;
  final InputStyle style;
  final int total;
  final List<Result> results;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final missed = results.where((r) => !r.correct).toList()..sort((a, b) => a.target.compareTo(b.target));
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = min(constraints.maxWidth - 32, 640.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: SizedBox(
              width: width,
              child: Column(
                spacing: 12,
                children: [
                  if (mode.pace.stopwatch)
                    _TimeHeadline(mode: mode, round: round, style: style, total: total, results: results)
                  else if (mode.pace.suddenDeath)
                    _StreakHeadline(mode: mode, round: round, total: total, results: results)
                  else
                    _ScoreHeadline(results: results),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(onPressed: onRestart, autofocus: true, child: const Text('Play again')),
                      OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('All modes')),
                    ],
                  ),
                  if (missed.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Review the ones you missed',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    _Review(mode: mode, missed: missed, width: width),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

TextStyle? _bigNumber(BuildContext context) =>
    Theme.of(context).textTheme.displayMedium
        ?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary);

TextStyle? _heading(BuildContext context) =>
    Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold);

/// Stopwatch modes: the time with penalties, compared with (and saved as) the personal best.
class _TimeHeadline extends StatefulWidget {
  const _TimeHeadline({
    required this.mode,
    required this.round,
    required this.style,
    required this.total,
    required this.results,
  });

  final GameMode mode;
  final Round round;
  final InputStyle style;
  final int total;
  final List<Result> results;

  @override
  State<_TimeHeadline> createState() => _TimeHeadlineState();
}

class _TimeHeadlineState extends State<_TimeHeadline> {
  /// The best before this run, kept while the new one is saved.
  int? _previousBest;
  late final int _time = runTime(widget.results);

  bool get _isBest => _previousBest == null || _time < _previousBest!;

  @override
  void initState() {
    super.initState();
    final store = StoreScope.read(context);
    final key = recordKey(widget.mode, widget.round, widget.style);
    _previousBest = store.record(key);
    if (_isBest) WidgetsBinding.instance.addPostFrameCallback((_) => store.saveRecord(key, _time));
  }

  @override
  Widget build(BuildContext context) {
    final penalties = widget.results.fold(0, (total, r) => total + r.penaltyMs);
    return Column(
      spacing: 4,
      children: [
        Text(_isBest ? 'New personal best!' : 'Finished!', style: _heading(context)),
        Text(formatDuration(_time), style: _bigNumber(context)),
        Text(
          '${countCorrect(widget.results)} of ${widget.total} correct'
          '${penalties > 0 ? ', including ${formatDuration(penalties)} of penalties' : ''}',
          textAlign: TextAlign.center,
        ),
        if (_previousBest case final best?)
          Text('${_isBest ? 'Previous best' : 'Personal best'}: ${formatDuration(best)}'),
      ],
    );
  }
}

/// Sudden-death modes: the streak, and the mistake that ended it.
class _StreakHeadline extends StatelessWidget {
  const _StreakHeadline({required this.mode, required this.round, required this.total, required this.results});

  final GameMode mode;
  final Round round;
  final int total;
  final List<Result> results;

  @override
  Widget build(BuildContext context) {
    final ending = results.last;
    final streak = countCorrect(results);
    return Column(
      spacing: 4,
      children: [
        Text(ending.correct ? 'Perfect run!' : 'Game over', style: _heading(context)),
        Text('$streak', style: _bigNumber(context)),
        Text('${streak == 1 ? 'card' : 'cards'} in a row, out of $total'),
        if (!ending.correct) ...[
          const SizedBox(height: 8),
          AnswerFeedback(mode: mode, stack: round.stack, result: ending),
        ],
      ],
    );
  }
}

class _ScoreHeadline extends StatelessWidget {
  const _ScoreHeadline({required this.results});

  final List<Result> results;

  @override
  Widget build(BuildContext context) {
    final hinted = countHinted(results);
    return Column(
      spacing: 4,
      children: [
        Text('Round complete', style: _heading(context)),
        Text(percent(score(results) / results.length), style: _bigNumber(context)),
        Text(
          '${countCorrect(results)} of ${results.length} correct${hinted > 0 ? ', $hinted of them with hints' : ''}',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// The missed questions: labeled cards, or the answered prompts as asked for modes that hide positions.
class _Review extends StatelessWidget {
  const _Review({required this.mode, required this.missed, required this.width});

  final GameMode mode;
  final List<Result> missed;
  final double width;

  @override
  Widget build(BuildContext context) {
    if (!mode.hidePositions) {
      final positions = {for (final r in missed) ...r.solution}.toList()..sort();
      final card = fitWidth(width, 4, gap: 10, max: 90);
      return CardGrid(
        positions: positions,
        gap: 10,
        builder: (p) => LabeledCard(position: p, width: card),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 24,
      runSpacing: 16,
      children: [
        for (final result in missed)
          PromptView(mode: mode, question: result, revealed: true, sizes: QuizSizes(width * 0.5)),
      ],
    );
  }
}
