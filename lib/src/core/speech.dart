/// Understanding spoken answers, and writing cards out for speech. Pure text handling.
library;

import 'cards.dart';
import 'positions.dart';

/// Spoken words for ranks, including common mishearings of short number words.
const _rankWords = {
  'ace': 'A',
  'one': 'A',
  '1': 'A',
  'two': '2',
  'to': '2',
  'too': '2',
  '2': '2',
  'three': '3',
  '3': '3',
  'four': '4',
  'for': '4',
  '4': '4',
  'five': '5',
  '5': '5',
  'six': '6',
  '6': '6',
  'seven': '7',
  '7': '7',
  'eight': '8',
  'ate': '8',
  '8': '8',
  'nine': '9',
  '9': '9',
  'ten': 'T',
  '10': 'T',
  'jack': 'J',
  'j': 'J',
  'queen': 'Q',
  'q': 'Q',
  'king': 'K',
  'k': 'K',
};

const _suitWords = {
  'spade': 'S',
  'spades': 'S',
  'heart': 'H',
  'hearts': 'H',
  'harts': 'H',
  'club': 'C',
  'clubs': 'C',
  'diamond': 'D',
  'diamonds': 'D',
};

const _ones = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];
const _tens = {'twenty': 20, 'thirty': 30, 'forty': 40, 'fourty': 40, 'fifty': 50};

List<String> _words(String transcript) => transcript
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim()
    .split(' ')
    .where((w) => w.isNotEmpty)
    .toList();

/// "the queen of hearts", "10 of spades", "QH" → card code, or null.
Card? parseSpokenCard(String transcript) {
  final tokens = _words(transcript);
  for (var i = 0; i < tokens.length; i++) {
    final rank = _rankWords[tokens[i]];
    if (rank == null) continue;
    for (final token in tokens.skip(i + 1)) {
      final suit = _suitWords[token];
      if (suit != null) return '$rank$suit';
    }
  }
  // Codes spelled out as typed ("QH", "10s").
  return parseCard(transcript);
}

/// "eleven", "forty two", "number 52" → 1..52, or null.
int? parseSpokenNumber(String transcript) {
  final tokens = _words(transcript);
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    int? value;
    if (RegExp(r'^\d+$').hasMatch(token)) {
      value = int.tryParse(token);
    } else if (_tens.containsKey(token)) {
      final ones = i + 1 < tokens.length ? _ones.indexOf(tokens[i + 1]) : -1;
      value = _tens[token]! + (ones > 0 && ones < 10 ? ones : 0);
    } else if (_ones.contains(token)) {
      value = _ones.indexOf(token);
    }
    if (value != null) return isPosition(value) ? value : null;
  }
  return null;
}

const _spokenRanks = {'10': 'T'};
const _spokenSuits = {'♠': 'S', '♥': 'H', '♣': 'C', '♦': 'D'};

/// Card symbols written out for speech: "Position 11 is Q♥" → "Position 11 is Queen of Hearts".
String toSpeech(String text) => text.replaceAllMapped(
  RegExp(r'\b(10|[2-9AJQK])([♠♥♣♦])'),
  (match) => cardName('${_spokenRanks[match[1]] ?? match[1]}${_spokenSuits[match[2]]}'),
);
