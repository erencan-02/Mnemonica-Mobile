/// Card model: a card is a two-character code, rank + suit, e.g. "QH" or "TS".
library;

const ranks = ['A', '2', '3', '4', '5', '6', '7', '8', '9', 'T', 'J', 'Q', 'K'];
const suits = ['S', 'H', 'C', 'D'];

/// A card code such as "QH". Kept as a string so it doubles as the image file name.
typedef Card = String;

const _rankNames = {
  'A': 'Ace',
  '2': 'Two',
  '3': 'Three',
  '4': 'Four',
  '5': 'Five',
  '6': 'Six',
  '7': 'Seven',
  '8': 'Eight',
  '9': 'Nine',
  'T': 'Ten',
  'J': 'Jack',
  'Q': 'Queen',
  'K': 'King',
};

const _suitNames = {'S': 'Spades', 'H': 'Hearts', 'C': 'Clubs', 'D': 'Diamonds'};
const _suitSymbols = {'S': '♠', 'H': '♥', 'C': '♣', 'D': '♦'};

/// Alternative spellings accepted when typing a card.
const _rankAliases = {'1': 'A', '10': 'T'};
const _suitAliases = {'♠': 'S', '♥': 'H', '♣': 'C', '♦': 'D'};

String rankOf(Card card) => card[0];
String suitOf(Card card) => card[1];

/// "Queen"
String rankName(Card card) => _rankNames[rankOf(card)]!;

/// "Hearts"
String suitName(Card card) => _suitNames[suitOf(card)]!;

/// "♥"
String suitSymbol(Card card) => _suitSymbols[suitOf(card)]!;

bool isRed(Card card) => suitOf(card) == 'H' || suitOf(card) == 'D';

/// Index of the card's suit in [suits], for sorting by suit.
int suitIndex(Card card) => suits.indexOf(suitOf(card));

/// "Queen of Hearts"
String cardName(Card card) => '${rankName(card)} of ${suitName(card)}';

/// "Q♥", "10♠"
String cardSymbol(Card card) {
  final rank = rankOf(card);
  return '${rank == 'T' ? '10' : rank}${suitSymbol(card)}';
}

final _cardPattern = RegExp(r'^(10|[2-9TJQKA1])([SHCD♠♥♣♦])$');

/// Leniently parses a typed card. Case and whitespace are ignored, ranks may be written as A/1 and
/// T/10, suits as letters or symbols: "qh", "Q♥", "10s", "1 d".
Card? parseCard(String input) {
  final match = _cardPattern.firstMatch(input.replaceAll(RegExp(r'\s+'), '').toUpperCase());
  if (match == null) return null;
  final rank = _rankAliases[match[1]] ?? match[1]!;
  final suit = _suitAliases[match[2]] ?? match[2]!;
  return ranks.contains(rank) && suits.contains(suit) ? '$rank$suit' : null;
}
