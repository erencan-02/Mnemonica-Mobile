/// Statistics per deck and position: how often each was asked, answered right, and how fast.
library;

import 'package:flutter/painting.dart' show Color, HSLColor;

import '../core/positions.dart';
import 'quiz.dart';

/// Answers given for one position: how many, how many right, their score and total time.
class Tally {
  const Tally({this.attempts = 0, this.correct = 0, this.points = 0, this.hinted = 0, this.ms = 0});

  final int attempts;
  final int correct;

  /// Total score: right answers less what hints cost.
  final double points;

  /// Answers that needed at least one hint.
  final int hinted;

  /// Total answer time in ms.
  final double ms;

  static const empty = Tally();

  /// Share of answers that were right.
  double get accuracy => correct / attempts;

  /// Share of the possible points scored: like accuracy, but hints count against it.
  double get scoreShare => points / attempts;

  double get averageMs => ms / attempts;

  Tally operator +(Tally other) => Tally(
    attempts: attempts + other.attempts,
    correct: correct + other.correct,
    points: points + other.points,
    hinted: hinted + other.hinted,
    ms: ms + other.ms,
  );

  Map<String, num> toJson() => {'attempts': attempts, 'correct': correct, 'points': points, 'hinted': hinted, 'ms': ms};

  /// A stored tally, or null if it is malformed or inconsistent. Fields older versions did not store
  /// are completed (no hints were used then).
  static Tally? fromJson(Object? json) {
    if (json is! Map) return null;
    bool count(Object? n) => n is num && n.isFinite && n >= 0;
    final attempts = json['attempts'], correct = json['correct'], ms = json['ms'];
    final points = json['points'] ?? correct, hinted = json['hinted'] ?? 0;
    if (![attempts, correct, ms, points, hinted].every(count)) return null;
    final tally = Tally(
      attempts: (attempts as num).round(),
      correct: (correct as num).round(),
      points: (points as num).toDouble(),
      hinted: (hinted as num).round(),
      ms: (ms as num).toDouble(),
    );
    final consistent =
        tally.attempts >= 1 &&
        tally.correct <= tally.attempts &&
        tally.points <= tally.correct &&
        tally.hinted <= tally.attempts;
    return consistent ? tally : null;
  }
}

/// Tallies per position of one deck.
typedef DeckStats = Map<int, Tally>;

/// Tallies per deck id, then position. Every mode counts towards the position it asked for.
typedef Stats = Map<String, DeckStats>;

/// Reads stored statistics, dropping anything malformed.
Stats parseStats(Object? json) => {
  if (json is Map)
    for (final MapEntry(key: deck, value: positions) in json.entries)
      if (deck is String && positions is Map)
        deck: {
          for (final MapEntry(:key, :value) in positions.entries)
            if (int.tryParse('$key') case final position? when isPosition(position)) position: ?Tally.fromJson(value),
        },
};

Map<String, Object> statsToJson(Stats stats) => {
  for (final MapEntry(key: deck, value: positions) in stats.entries)
    deck: {for (final MapEntry(:key, :value) in positions.entries) '$key': value.toJson()},
};

/// Counts one answer towards every position of its solution: a single-card answer towards that
/// card, a selection (e.g. the four Queens) towards each card in it, right if it was picked.
Stats addResult(Stats stats, String deck, Result result) {
  final single = result.solution.length == 1;
  final positions = {...?stats[deck]};
  for (final position in result.solution) {
    final tally = positions[position] ?? Tally.empty;
    final correct = single ? result.correct : (result.given ?? const []).contains(position);
    positions[position] =
        tally +
        Tally(
          attempts: 1,
          correct: correct ? 1 : 0,
          points: single ? result.points : (correct ? 1 : 0),
          hinted: result.hints > 0 ? 1 : 0,
          ms: result.ms / result.solution.length,
        );
  }
  return {...stats, deck: positions};
}

/// Forgets one deck's statistics.
Stats resetDeck(Stats stats, String deck) => {...stats}..remove(deck);

/// All of a deck's answers added up.
Tally totals(DeckStats? positions) => (positions ?? const {}).values.fold(Tally.empty, (sum, t) => sum + t);

/// Red (0 % right) through yellow to green (100 %).
Color heatColor(double share) => HSLColor.fromAHSL(1, share.clamp(0, 1) * 120, 0.7, 0.42).toColor();

/// The practised positions needing most work: lowest score first (hints count against it), then slowest.
List<int> weakest(DeckStats? positions, {int count = 8}) {
  final entries = (positions ?? const {}).entries.toList()
    ..sort((a, b) {
      final byShare = a.value.scoreShare.compareTo(b.value.scoreShare);
      return byShare != 0 ? byShare : b.value.averageMs.compareTo(a.value.averageMs);
    });
  return [for (final e in entries.take(count)) e.key];
}
