/// One round of a mode: the question view while playing, then the summary.
library;

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/stacks.dart';
import '../../game/modes.dart';
import '../../game/quiz.dart';
import '../../state/cues.dart';
import '../../state/store.dart';
import '../theme.dart';
import 'answers.dart';
import 'prompt.dart';
import 'summary.dart';

class QuizView extends StatefulWidget {
  const QuizView({super.key, required this.mode, required this.round, required this.style, required this.timeLimit});

  final GameMode mode;
  final Round round;
  final InputStyle style;

  /// Seconds per question, or null for no timer.
  final int? timeLimit;

  @override
  State<QuizView> createState() => _QuizViewState();
}

int _now() => DateTime.now().millisecondsSinceEpoch;

class _QuizViewState extends State<QuizView> {
  late QuizState _quiz = _newQuiz();
  Timer? _ticker;
  int _clock = _now();

  QuizState _newQuiz() => QuizState(
    questions: buildQuestions(widget.mode, widget.round, Random()),
    pace: widget.mode.pace,
    askedAt: _now(),
  );

  /// Ticks while a question waits for an answer and something on screen counts time.
  bool get _timed => widget.timeLimit != null || widget.mode.pace.stopwatch;

  bool get _asking => _quiz.question != null && !_quiz.isAnswered;

  int? get _secondsLeft {
    final limit = widget.timeLimit;
    if (limit == null) return null;
    return max(0, limit - (_clock - _quiz.askedAt) ~/ 1000);
  }

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker() {
    if (_timed && _asking) {
      _ticker ??= Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _tick() {
    final before = _secondsLeft;
    setState(() => _clock = _now());
    final left = _secondsLeft;
    if (left == null || left == before) return;
    if (left == 0) {
      _update((quiz) => quiz.timeout(_now()));
    } else if (left <= 3) {
      StoreScope.read(context).cue(Cue.tick);
    }
  }

  /// Applies a transition; a new result is counted in the statistics (which plays its cue).
  void _update(QuizState Function(QuizState quiz) change) {
    final before = _quiz.results.length;
    setState(() {
      _quiz = change(_quiz);
      _clock = _now();
    });
    if (_quiz.results.length > before) StoreScope.read(context).countResult(_quiz.results.last);
    _syncTicker();
  }

  void _restart() => _update((_) => _newQuiz());

  @override
  Widget build(BuildContext context) {
    if (_quiz.total == 0) {
      return const _Notice('This mode needs more cards. Widen the card range in the settings.');
    }
    final question = _quiz.question;
    if (question == null) {
      return Summary(
        mode: widget.mode,
        round: widget.round,
        style: widget.style,
        total: _quiz.total,
        results: _quiz.results,
        onRestart: _restart,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // Laid out at the screen's width (at most a tablet column) and centred, then scaled down if
        // taller than the screen, so a question never scrolls.
        final width = min(constraints.maxWidth - 24, 640.0);
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _questionView(question, QuizSizes(width, height: constraints.maxHeight)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _questionView(Question question, QuizSizes sizes) {
    final mode = widget.mode;
    final store = StoreScope.of(context);
    final result = _quiz.result;
    final secondsLeft = _secondsLeft;
    final hurry = secondsLeft != null && secondsLeft <= 3 && _asking;
    final previous = _quiz.index > 0 ? _quiz.results[_quiz.index - 1] : null;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        DefaultTextStyle.merge(
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            // The texts give way (fade out) on narrow screens, the timers never.
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  'Question ${_quiz.index + 1} of ${_quiz.total}',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ),
              if (mode.pace.stopwatch)
                _Timer(
                  icon: Icons.timer_outlined,
                  text: formatDuration(runTime(_quiz.results) + (_asking ? max(0, _clock - _quiz.askedAt) : 0)),
                ),
              if (secondsLeft != null) _Timer(icon: Icons.schedule, text: '${secondsLeft}s', urgent: hurry),
              Flexible(
                child: Text(
                  '${countCorrect(_quiz.results)} correct',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ),
            ],
          ),
        ),
        ProgressDots(total: _quiz.total, index: _quiz.index, results: _quiz.results),
        PromptView(mode: mode, question: question, revealed: result != null, sizes: sizes),
        _Blink(
          active: hurry,
          child: Text(
            mode.question(question, store.stack),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: hurry ? Tone.danger : null,
            ),
          ),
        ),
        // Its space stays once answered, so nothing moves.
        if (mode.offersHints)
          Visibility.maintain(
            visible: result == null,
            child: HintBar(
              card: store.stack.cardAt(question.target),
              used: _quiz.hintsUsed,
              onHint: () => _update((q) => q.hint()),
            ),
          ),
        answerWidget(
          AnswerProps(
            mode: mode,
            question: question,
            range: widget.round.range.positions,
            result: result,
            onAnswer: (given) => _update((q) => q.answer(given, _now())),
            sizes: sizes,
          ),
          widget.style,
          // Keyed by question so typed text, picks and listening reset.
          key: ValueKey(_quiz.index),
        ),
        // Reserved space, so nothing jumps when feedback appears.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 96),
          child: result != null
              ? AnswerFeedback(
                  mode: mode,
                  stack: store.stack,
                  result: result,
                  onNext: () => _update((q) => q.next(_now())),
                  last: _quiz.lastQuestion,
                )
              // Answers that moved on by themselves (timeouts, auto-advancing modes) are reported on the next question.
              : previous != null && (previous.given == null || mode.pace.autoAdvance)
              ? AnswerFeedback(mode: mode, stack: store.stack, result: previous)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

class _Timer extends StatelessWidget {
  const _Timer({required this.icon, required this.text, this.urgent = false});

  final IconData icon;
  final String text;
  final bool urgent;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 3,
    children: [
      Icon(icon, size: 15, color: urgent ? Tone.danger : null),
      Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: urgent ? Tone.danger : null,
        ),
      ),
    ],
  );
}

/// Fades its child in and out while [active] (the question when time is running out).
class _Blink extends StatefulWidget {
  const _Blink({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Blink> createState() => _BlinkState();
}

class _BlinkState extends State<_Blink> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    lowerBound: 0.25,
  );

  @override
  void didUpdateWidget(_Blink old) {
    super.didUpdateWidget(old);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.active && !reduceMotion) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.value = 1;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _controller, child: widget.child);
}

/// One dot per question: green right, amber right with hints, red wrong, grey unanswered; the current one outlined.
class ProgressDots extends StatelessWidget {
  const ProgressDots({super.key, required this.total, required this.index, required this.results});

  final int total;
  final int index;
  final List<Result> results;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 5,
      runSpacing: 5,
      children: [
        for (var i = 0; i < total; i++)
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: switch (i < results.length ? results[i] : null) {
                null => scheme.surfaceContainerHighest,
                final r when !r.correct => Tone.danger,
                final r when r.hints > 0 => Tone.warning,
                _ => Tone.success,
              },
              border: i == index
                  ? Border.all(color: scheme.onSurface, width: 2)
                  : Border.all(color: scheme.outlineVariant),
            ),
          ),
      ],
    );
  }
}

/// Reveals the answer card bit by bit (colour, suit, rank); each hint costs part of the point.
class HintBar extends StatelessWidget {
  const HintBar({super.key, required this.card, required this.used, required this.onHint});

  final String card;
  final int used;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final hint in hints.take(used))
        Chip(
          label: Text(hint.reveal(card)),
          visualDensity: VisualDensity.compact,
          backgroundColor: Tone.warning.withValues(alpha: 0.15),
          side: const BorderSide(color: Tone.warning),
        ),
      if (used < hints.length)
        OutlinedButton.icon(
          onPressed: onHint,
          style: OutlinedButton.styleFrom(
            foregroundColor: Tone.warning,
            side: const BorderSide(color: Tone.warning),
            visualDensity: VisualDensity.compact,
          ),
          icon: const Icon(Icons.help_outline, size: 18),
          label: Text('Hint: ${hints[used].label.toLowerCase()} (−${(hintCost * 100).round()}%)'),
        ),
    ],
  );
}

/// The outcome of the question just answered, or of the previous one if it moved on by itself.
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.mode,
    required this.stack,
    required this.result,
    this.onNext,
    this.last = false,
  });

  final GameMode mode;
  final MemorizedStack stack;
  final Result result;
  final VoidCallback? onNext;

  /// Moving on ends the round.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final verdict = switch (result) {
      Result(correct: true, hints: > 0) => 'Correct, with ${plural(result.hints, 'hint')}. ',
      Result(correct: true) => 'Correct! ',
      Result(given: null) => "Time's up! ",
      Result(:final given?) => 'Not quite, you answered ${mode.answer.format(given, stack)}. ',
    };
    final tone = result.correct ? Tone.success : (result.given == null ? Tone.warning : Tone.danger);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: tone, width: 5)),
          ),
          child: Text('$verdict${mode.explain(result, stack)}.', textAlign: TextAlign.center),
        ),
        if (onNext != null)
          FilledButton(onPressed: onNext, autofocus: true, child: Text(last ? 'See results' : 'Next →')),
      ],
    );
  }
}
