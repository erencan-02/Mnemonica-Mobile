/// One round of questions: a pure state machine (each action carries its time), plus scoring.
library;

import '../core/cards.dart';
import 'modes.dart';

/// What each successive hint reveals about the answer card. Add a step by adding an entry.
final List<({String label, String Function(Card card) reveal})> hints = [
  (label: 'Colour', reveal: (card) => isRed(card) ? 'Red' : 'Black'),
  (label: 'Suit', reveal: (card) => '${suitSymbol(card)} ${suitName(card)}'),
  (label: 'Rank', reveal: rankName),
];

/// Share of a question's point each hint costs: with every hint used, a right answer still scores a quarter.
final double hintCost = 1 / (hints.length + 1);

/// The outcome of one question, with the question as it was asked.
class Result extends Facts {
  const Result({
    required super.target,
    super.context,
    required super.solution,
    required this.given,
    required this.correct,
    required this.ms,
    required this.hints,
  });

  /// The positions answered (one for most modes, sorted), or null when time ran out.
  final List<int>? given;
  final bool correct;

  /// Milliseconds from showing the question to the answer.
  final int ms;

  /// Hints used before answering.
  final int hints;

  /// Its score: 1 for a right answer, minus [hintCost] per hint used; 0 when wrong.
  double get points => correct ? 1 - hints * hintCost : 0;

  /// Seconds added to a stopwatch run for it (see [penaltySeconds]).
  int get penaltyMs => ((1 - points) * penaltySeconds * 1000).round();
}

/// Seconds added to a stopwatch run per point lost: a wrong answer adds all of it, each hint a share.
const penaltySeconds = 5;

/// A stopwatch run's score: answer time plus penalties, in ms. Lower is better.
int runTime(Iterable<Result> results) => results.fold(0, (total, r) => total + r.ms + r.penaltyMs);

/// Total score of a round: one point per right answer, less what hints cost.
double score(Iterable<Result> results) => results.fold(0.0, (total, r) => total + r.points);

int countCorrect(Iterable<Result> results) => results.where((r) => r.correct).length;

int countHinted(Iterable<Result> results) => results.where((r) => r.hints > 0).length;

/// Immutable quiz progress. Every transition returns a new state.
class QuizState {
  const QuizState({
    required this.questions,
    required this.pace,
    required this.askedAt,
    this.index = 0,
    this.results = const [],
    this.hintsUsed = 0,
  });

  /// One per question, asked in this order.
  final List<Question> questions;
  final Pace pace;
  final int index;
  final List<Result> results;

  /// When the current question was shown (ms timestamp).
  final int askedAt;

  /// Hints used so far on the current question.
  final int hintsUsed;

  int get total => questions.length;

  bool get finished => index >= questions.length;

  Question? get question => finished ? null : questions[index];

  bool get isAnswered => results.length > index;

  /// The current question's result, once answered.
  Result? get result => isAnswered ? results[index] : null;

  /// Whether moving on from the answered question ends the round.
  bool get lastQuestion => isAnswered && _following >= questions.length;

  /// Index after the current question: the next one, or the end after a mistake in sudden death.
  int get _following => pace.suddenDeath && !results[index].correct ? questions.length : index + 1;

  QuizState _copy({int? index, List<Result>? results, int? askedAt, int? hintsUsed}) => QuizState(
    questions: questions,
    pace: pace,
    index: index ?? this.index,
    results: results ?? this.results,
    askedAt: askedAt ?? this.askedAt,
    hintsUsed: hintsUsed ?? this.hintsUsed,
  );

  QuizState _record(List<int>? answer, int at) {
    final q = questions[index];
    final given = answer == null ? null : ([...answer]..sort());
    final result = Result(
      target: q.target,
      context: q.context,
      solution: q.solution,
      given: given,
      correct: given != null && isSolution(given, q.solution),
      ms: at - askedAt,
      hints: hintsUsed,
    );
    return _copy(results: [...results, result]);
  }

  /// Records the answer and moves straight on, without waiting for "next".
  QuizState _recordAndAdvance(List<int>? given, int at) {
    final answered = _record(given, at);
    return answered._copy(index: answered._following, askedAt: at, hintsUsed: 0);
  }

  QuizState answer(List<int> given, int at) {
    if (finished || isAnswered) return this;
    return pace.autoAdvance ? _recordAndAdvance(given, at) : _record(given, at);
  }

  /// Time ran out: counts as wrong and moves straight on.
  QuizState timeout(int at) => finished || isAnswered ? this : _recordAndAdvance(null, at);

  QuizState hint() => finished || isAnswered || hintsUsed >= hints.length ? this : _copy(hintsUsed: hintsUsed + 1);

  QuizState next(int at) => !finished && isAnswered ? _copy(index: _following, askedAt: at, hintsUsed: 0) : this;
}
