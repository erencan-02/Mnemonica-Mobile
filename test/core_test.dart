import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mnemonica/src/core/cards.dart';
import 'package:mnemonica/src/core/choices.dart';
import 'package:mnemonica/src/core/format.dart';
import 'package:mnemonica/src/core/positions.dart';
import 'package:mnemonica/src/core/speech.dart';
import 'package:mnemonica/src/core/stacks.dart';

void main() {
  group('cards', () {
    test('names cards', () {
      expect(cardName('QH'), 'Queen of Hearts');
      expect(cardSymbol('TS'), '10♠');
      expect(cardSymbol('AD'), 'A♦');
      expect(isRed('3D'), isTrue);
      expect(isRed('3C'), isFalse);
      expect(suitIndex('AS'), 0);
      expect(suitIndex('AD'), 3);
    });

    test('parses typed cards leniently', () {
      expect(parseCard('qh'), 'QH');
      expect(parseCard('Q♥'), 'QH');
      expect(parseCard('10s'), 'TS');
      expect(parseCard(' 1 d '), 'AD');
      expect(parseCard('11H'), isNull);
      expect(parseCard('QX'), isNull);
      expect(parseCard(''), isNull);
    });
  });

  group('stacks', () {
    test('has unique ids, Mnemonica first as the default', () {
      expect(stacks.map((s) => s.id).toSet().length, stacks.length);
      expect(defaultStack.id, 'mnemonica');
      expect(findStack('aronson')?.name, 'Aronson');
      expect(findStack('nope'), isNull);
    });

    test('knows the published orders', () {
      final mnemonica = findStack('mnemonica')!;
      expect(mnemonica.cardAt(1), '4C');
      expect(mnemonica.cardAt(52), '9D');
      expect(mnemonica.positionOf('QH'), 11);
      expect(findStack('aronson')!.cardAt(1), 'JS');
      expect(findStack('si-stebbins')!.cards.take(4), ['AC', '4H', '7S', 'TD']);
      expect(findStack('eight-kings')!.cards.take(4), ['8C', 'KH', '3S', 'TD']);
      for (final stack in stacks) {
        expect(stack.cards.toSet().length, 52, reason: stack.id);
      }
    });

    test('rejects incomplete or invalid orders', () {
      expect(() => MemorizedStack(id: 'x', name: 'x', description: '', cards: ['AS']), throwsArgumentError);
      expect(() => listed('AS ZZ'), throwsArgumentError);
    });
  });

  group('positions', () {
    test('lists the positions of a range', () {
      expect(const Range(3, 6).positions, [3, 4, 5, 6]);
      expect(Range.full.positions.length, 52);
      expect(Range.full.isFull, isTrue);
      expect(const Range(1, 10).isFull, isFalse);
    });

    test('places a middle card at every offset of its neighbourhood', () {
      final starts = <int>{};
      final random = Random(1);
      for (var i = 0; i < 200; i++) {
        starts.add(neighbourhood(20, Range.full, 4, random).first);
      }
      expect(starts, {17, 18, 19, 20});
    });

    test('keeps neighbourhoods inside the range, around the card', () {
      final random = Random(2);
      expect(neighbourhood(1, Range.full, 4, random), [1, 2, 3, 4]);
      expect(neighbourhood(52, Range.full, 4, random), [49, 50, 51, 52]);
      for (var i = 0; i < 200; i++) {
        final range = Range(5, 5 + random.nextInt(10));
        final position = range.from + random.nextInt(range.length);
        final window = neighbourhood(position, range, 4, random);
        expect(window, contains(position));
        expect(window.first, greaterThanOrEqualTo(range.from));
        expect(window.last, lessThanOrEqualTo(range.to));
        expect(window.length, min(4, range.length));
      }
    });

    test('parses positions and bounded integers', () {
      expect(parsePosition(' 52 '), 52);
      expect(parsePosition('0'), isNull);
      expect(parsePosition('53'), isNull);
      expect(parsePosition('7.5'), isNull);
      expect(parseInteger('300', 1, 300), 300);
      expect(parseInteger('-1', 1, 300), isNull);
    });
  });

  group('choices', () {
    test('shuffles without losing items', () {
      final items = List.generate(20, (i) => i);
      expect(shuffled(items, Random(3))..sort(), items);
    });

    test('builds distinct choices with the answer, preferring the given distractors', () {
      for (var seed = 0; seed < 50; seed++) {
        final choices = buildChoices(answer: 10, preferred: [9, 11, 6], pool: allPositions, random: Random(seed));
        expect(choices.length, 4);
        expect(choices.toSet().length, 4);
        expect(choices, containsAll([10, 9, 11, 6]));
      }
    });

    test('ignores preferred values outside the pool and uses the fallback only when needed', () {
      final choices = buildChoices(
        answer: 2,
        preferred: [40],
        pool: [1, 2, 3],
        fallback: allPositions,
        exclude: [3],
        random: Random(4),
      );
      expect(choices, containsAll([1, 2]));
      expect(choices, isNot(contains(3)));
      expect(choices.length, 4);
    });
  });

  group('format', () {
    test('formats durations', () {
      expect(formatDuration(0), '0.0 s');
      expect(formatDuration(12345), '12.3 s');
      expect(formatDuration(65200), '1:05.2');
      expect(formatDuration(-5), '0.0 s');
      expect(percent(0.426), '43%');
      expect(plural(1, 'card'), '1 card');
      expect(plural(2, 'card'), '2 cards');
    });
  });

  group('speech', () {
    test('understands spoken cards', () {
      expect(parseSpokenCard('the queen of hearts'), 'QH');
      expect(parseSpokenCard('10 of spades'), 'TS');
      expect(parseSpokenCard('for of diamonds'), '4D');
      expect(parseSpokenCard('QH'), 'QH');
      expect(parseSpokenCard('hello'), isNull);
    });

    test('understands spoken numbers', () {
      expect(parseSpokenNumber('eleven'), 11);
      expect(parseSpokenNumber('forty two'), 42);
      expect(parseSpokenNumber('number 52'), 52);
      expect(parseSpokenNumber('fifty five'), isNull);
      expect(parseSpokenNumber('nothing'), isNull);
    });

    test('writes card symbols out for speech', () {
      expect(toSpeech('Position 11 is Q♥'), 'Position 11 is Queen of Hearts');
      expect(toSpeech('10♠ is followed by A♦'), 'Ten of Spades is followed by Ace of Diamonds');
    });
  });
}
