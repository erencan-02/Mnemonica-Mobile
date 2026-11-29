import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mnemonica/src/core/positions.dart';
import 'package:mnemonica/src/core/stacks.dart';
import 'package:mnemonica/src/game/modes.dart';
import 'package:mnemonica/src/game/quiz.dart';
import 'package:mnemonica/src/game/settings.dart';
import 'package:mnemonica/src/game/stats.dart';

GameMode mode(String id) => findMode(id)!;

final mnemonica = findStack('mnemonica')!;
final full = Round(mnemonica, Range.full);

Question ask(String id, int target, {Round? round, int seed = 0}) =>
    makeQuestion(mode(id), target, round ?? full, Random(seed));

QuizState start(String id, {Round? round, int seed = 0}) =>
    QuizState(questions: buildQuestions(mode(id), round ?? full, Random(seed)), pace: mode(id).pace, askedAt: 0);

/// Answers the current question right (or wrong) at time [at].
QuizState play(QuizState state, {bool right = true, int at = 1000}) {
  final q = state.question!;
  final given = right ? q.solution : [q.solution.first == 1 ? 2 : q.solution.first - 1];
  return state.answer(given, at);
}

void main() {
  test('answers parse typed cards and positions into positions', () {
    expect(AnswerKind.card.parse('qh', mnemonica), 11);
    expect(AnswerKind.card.parse('xx', mnemonica), isNull);
    expect(AnswerKind.position.parse('11', mnemonica), 11);
    expect(AnswerKind.position.hear('eleven', mnemonica), 11);
    expect(AnswerKind.card.hear('queen of hearts', mnemonica), 11);
    expect(AnswerKind.card.format([11], mnemonica), 'Q♥');
    expect(AnswerKind.selection.format([46, 11, 13], mnemonica), '11, 13 and 46');
  });

  test('every mode builds valid questions for every range', () {
    final random = Random(5);
    for (final m in modes) {
      for (final range in [Range.full, const Range(1, 10), const Range(20, 23), const Range(7, 7)]) {
        for (final q in buildQuestions(m, Round(mnemonica, range), random)) {
          expect(q.solution, isNotEmpty);
          for (final p in [...q.solution, ...q.context]) {
            expect(p, inInclusiveRange(range.from, range.to), reason: '${m.id} $range');
          }
          if (m.answer != AnswerKind.selection) {
            expect(q.choices, contains(q.target));
            expect(q.choices.toSet().length, q.choices.length);
            // Cards shown in the prompt are never wrong options.
            expect(q.choices.toSet().intersection(q.context.toSet()).difference({q.target}), isEmpty);
          }
        }
      }
    }
  });

  test('a shuffled round asks every position in range once', () {
    final questions = buildQuestions(mode('number-to-card'), Round(mnemonica, const Range(5, 14)), Random(1));
    expect(questions.map((q) => q.target).toList()..sort(), const Range(5, 14).positions);
  });

  test('grid shows the target in a window of 4 neighbours, not offered as choices', () {
    final q = ask('grid', 20);
    expect(q.context.length, 4);
    expect(q.context, contains(20));
    expect(q.choices.where((c) => c != 20 && q.context.contains(c)), isEmpty);
  });

  test('next card asks every card but the first, after its predecessor', () {
    final targets = questionTargets(mode('next-card'), const Range(1, 10), mnemonica);
    expect(targets, const Range(2, 10).positions);
    final q = ask('next-card', 12);
    expect(q.context, [11]);
    expect(q.choices, isNot(contains(11)));
    expect(mode('next-card').explain(q, mnemonica), 'Q♥ is followed by 3♦');
  });

  test('distance counts 2 to 10 places from a card inside the range', () {
    expect(questionTargets(mode('distance'), const Range(1, 10), mnemonica), const Range(3, 10).positions);
    for (var seed = 0; seed < 100; seed++) {
      final q = ask('distance', 30, seed: seed);
      expect(distanceOf(q), inInclusiveRange(2, 10));
    }
    final q = ask('distance', 13, seed: 3);
    expect(mode('distance').question(q, mnemonica), 'Which card is ${distanceOf(q)} places after it?');
  });

  test('survival asks in order, moves on by itself and ends at the first mistake', () {
    var state = start('survival', round: Round(mnemonica, const Range(1, 5)));
    expect(state.questions.map((q) => q.target), [2, 3, 4, 5]);
    state = play(state);
    expect(state.index, 1);
    expect(state.isAnswered, isFalse);
    state = play(state, right: false);
    expect(state.finished, isTrue);
    expect(countCorrect(state.results), 1);
  });

  test('survival ends on a timeout', () {
    final state = start('survival').timeout(5000);
    expect(state.finished, isTrue);
    expect(state.results.single.given, isNull);
  });

  test('speed run keeps going after mistakes and adds 5 s per mistake', () {
    var state = start('speed-run', round: Round(mnemonica, const Range(1, 4)));
    state = play(state, right: false, at: 1000);
    state = play(state, at: 3000);
    state = play(state, at: 4000);
    expect(state.finished, isTrue);
    expect(runTime(state.results), 4000 + 5000);
  });

  test('records are kept per mode, deck, range and answer style', () {
    expect(recordKey(mode('speed-run'), full, InputStyle.choice), 'speed-run:mnemonica:1-52:choice');
    expect(parseRecords({'a': 1200, 'b': -1, 'c': 'x'}), {'a': 1200});
    expect(parseRecords('nope'), isEmpty);
  });

  test('in-order modes keep repeated choices in their slots and avoid the next answer', () {
    final questions = buildQuestions(mode('survival'), full, Random(7));
    for (var i = 1; i < questions.length; i++) {
      final previous = questions[i - 1].choices, current = questions[i].choices;
      for (var slot = 0; slot < current.length; slot++) {
        if (previous.contains(current[slot]) && current.contains(previous[slot])) {
          expect(current[slot], previous[slot]);
        }
      }
      // The answer to the next question is never a wrong option now.
      final wrong = questions[i - 1].choices.where((c) => c != questions[i - 1].target);
      expect(wrong, isNot(contains(questions[i].target)));
    }
  });

  test('keepChoicesInPlace fills the remaining slots with new choices, in order', () {
    final kept = keepChoicesInPlace(const [
      Question(target: 1, solution: [1], choices: [1, 2, 3, 4]),
      Question(target: 5, solution: [5], choices: [5, 3, 6, 1]),
    ]);
    expect(kept[1].choices, [1, 5, 3, 6]);
  });

  test('hints reveal colour, suit and rank, cost a quarter each, and reset per question', () {
    expect(hints.map((h) => h.reveal('QH')), ['Red', '♥ Hearts', 'Queen']);
    var state = start('number-to-card');
    state = state.hint().hint().hint().hint();
    expect(state.hintsUsed, 3);
    state = play(state);
    expect(state.result!.points, closeTo(0.25, 1e-9));
    state = state.next(2000);
    expect(state.hintsUsed, 0);
    expect(mode('number-to-card').offersHints, isTrue);
    expect(mode('card-to-number').offersHints, isFalse);
  });

  test('scores, times and keeps each question with its result', () {
    var state = start('number-to-card', round: Round(mnemonica, const Range(1, 2)));
    state = play(state, at: 1500);
    expect(state.result!.ms, 1500);
    expect(state.lastQuestion, isFalse);
    state = state.next(2000);
    state = play(state, right: false, at: 2500);
    expect(state.lastQuestion, isTrue);
    state = state.next(3000);
    expect(state.finished, isTrue);
    expect(score(state.results), 1);
    expect(state.answer([1], 4000), same(state));
  });

  test('find all four asks each rank once and wants every card of it', () {
    final targets = questionTargets(mode('find-four'), Range.full, mnemonica);
    expect(targets.length, 13);
    final q = ask('find-four', 11);
    expect(q.solution.map(mnemonica.cardAt).toList(), everyElement(startsWith('Q')));
    expect(q.solution.length, 4);
    expect(mode('find-four').question(q, mnemonica), 'Where are the four Queens?');
    expect(isSolution(q.solution.reversed.toList(), q.solution), isTrue);
    expect(isSolution(q.solution.sublist(1), q.solution), isFalse);
  });

  test('spot the error swaps the target with another card of an 8-card stretch', () {
    final m = mode('spot-the-error');
    for (var seed = 0; seed < 50; seed++) {
      final q = ask('spot-the-error', 20, seed: seed);
      expect(q.context.length, 8);
      expect(q.solution, contains(20));
      expect(q.solution.length, 2);
      expect(displayedAt(m, q.solution[0], q), q.solution[1]);
      expect(displayedAt(m, q.solution[1], q), q.solution[0]);
    }
    expect(questionTargets(m, const Range(5, 5), mnemonica), isEmpty);
  });

  test('settings fall back to defaults and round-trip through JSON', () {
    expect(Settings.fromJson(null).toJson(), Settings.defaults.toJson());
    expect(Settings.fromJson({'stack': 'nope', 'start': 99, 'timerSeconds': 0}).toJson(), Settings.defaults.toJson());
    final custom = Settings.defaults.copyWith(
      stack: 'aronson',
      answerStyle: InputStyle.type,
      limitEnabled: true,
      start: 20,
      limit: 11,
    );
    final restored = Settings.fromJson(custom.toJson());
    expect(restored.toJson(), custom.toJson());
    expect(restored.range, const Range(11, 20));
    expect(restored.selectedStack.id, 'aronson');
    expect(Settings.defaults.timeLimit, isNull);
    expect(Settings.defaults.copyWith(timerEnabled: true, timerSeconds: 5).timeLimit, 5);
    expect(Settings.defaults.range, Range.full);
  });

  group('statistics', () {
    Result result(
      int target, {
      bool correct = true,
      int ms = 1000,
      int hints = 0,
      List<int>? solution,
      List<int>? given,
    }) => Result(
      target: target,
      solution: solution ?? [target],
      given: given ?? [correct ? target : target + 1],
      correct: correct,
      ms: ms,
      hints: hints,
    );

    test('counts answers per deck and position', () {
      var stats = addResult({}, 'mnemonica', result(5));
      stats = addResult(stats, 'mnemonica', result(5, correct: false, ms: 3000));
      stats = addResult(stats, 'aronson', result(5));
      final tally = stats['mnemonica']![5]!;
      expect([tally.attempts, tally.correct, tally.ms], [2, 1, 4000]);
      expect(tally.accuracy, 0.5);
      expect(totals(stats['mnemonica']).attempts, 2);
      expect(resetDeck(stats, 'mnemonica').keys, ['aronson']);
    });

    test('lists the weakest positions: lowest score, then slowest', () {
      var stats = addResult({}, 'm', result(1));
      stats = addResult(stats, 'm', result(2, correct: false));
      stats = addResult(stats, 'm', result(3, ms: 9000));
      stats = addResult(stats, 'm', result(4, hints: 2));
      expect(weakest(stats['m']), [2, 4, 3, 1]);
    });

    test('count each card of a selection, right if it was picked', () {
      final stats = addResult({}, 'm', result(1, correct: false, solution: [1, 2], given: [1, 3], ms: 2000));
      expect(stats['m']![1]!.correct, 1);
      expect(stats['m']![2]!.correct, 0);
      expect(stats['m']![2]!.ms, 1000);
    });

    test('round-trip through JSON, dropping anything malformed', () {
      final stats = addResult({}, 'm', result(7, hints: 1));
      expect(statsToJson(parseStats(statsToJson(stats))), statsToJson(stats));
      final parsed = parseStats({
        'm': {
          '7': {'attempts': 1, 'correct': 1, 'ms': 10},
          '99': {'attempts': 1, 'correct': 1, 'ms': 10},
          '8': {'attempts': 1, 'correct': 2, 'ms': 10},
          '9': 'x',
        },
        'x': 3,
      });
      expect(parsed.keys, ['m']);
      expect(parsed['m']!.keys, [7]);
      expect(parsed['m']![7]!.points, 1);
    });

    test('colours from red to green', () {
      expect(heatColor(0).r, greaterThan(heatColor(0).g));
      expect(heatColor(1).g, greaterThan(heatColor(1).r));
    });
  });
}
