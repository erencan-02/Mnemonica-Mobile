/// The game modes, as data: adding a mode means adding a [GameMode] to [modes].
///
/// Every question and every answer is expressed as stack positions (1..52): an answer is the list
/// of positions given (one, for most modes). The answer kind decides how positions are shown and
/// given: as a card face, as a number, or by selecting several positions in a grid. Which card sits
/// at a position depends on the memorized deck ([MemorizedStack]) being practised.
library;

import 'dart:math';

import '../core/cards.dart';
import '../core/choices.dart';
import '../core/positions.dart';
import '../core/speech.dart';
import '../core/stacks.dart';

enum AnswerKind {
  card(
    label: 'Card',
    placeholder: 'e.g. QH, 4s, 10D',
    invalidHint: 'Type a card code like QH, 4S or 10D.',
    sayLike: '"Queen of hearts"',
  ),
  position(label: 'Position', placeholder: '1 – 52', invalidHint: 'Type a number from 1 to 52.', sayLike: '"Eleven"'),
  // Selections are made by tapping, not typed or spoken.
  selection(label: 'Positions', placeholder: '', invalidHint: '', sayLike: '');

  const AnswerKind({required this.label, required this.placeholder, required this.invalidHint, required this.sayLike});

  final String label;
  final String placeholder;
  final String invalidHint;

  /// What to say, as an example of a spoken answer.
  final String sayLike;

  /// Typed text to a position, or null if it is not a valid answer.
  int? parse(String input, MemorizedStack stack) => switch (this) {
    card => switch (parseCard(input)) {
      final c? => stack.positionOf(c),
      null => null,
    },
    position => parsePosition(input),
    selection => null,
  };

  /// Spoken text (a speech recognition transcript) to a position, or null.
  int? hear(String transcript, MemorizedStack stack) => switch (this) {
    card => switch (parseSpokenCard(transcript)) {
      final c? => stack.positionOf(c),
      null => null,
    },
    position => parseSpokenNumber(transcript),
    selection => null,
  };

  /// Given positions as text in this kind: "Q♥", "11", "11, 13 and 46".
  String format(List<int> given, MemorizedStack stack) =>
      this == card ? given.map((p) => cardSymbol(stack.cardAt(p))).join(', ') : listPositions(given);
}

/// "11", "11 and 13", "11, 13 and 46"
String listPositions(List<int> positions) {
  final sorted = ([...positions]..sort()).map((p) => '$p').toList();
  return sorted.length <= 1 ? sorted.join() : '${sorted.sublist(0, sorted.length - 1).join(', ')} and ${sorted.last}';
}

/// How a question is shown.
enum PromptKind {
  /// A card back with the target's position.
  position,

  /// The target's card face.
  card,

  /// The context cards in a row, the target greyed out.
  window,

  /// The context card, an arrow (labelled +n when more than one place ahead), and a greyed-out card.
  ahead,

  /// The solution's cards face up, in suit order (so their order gives nothing away).
  set,

  /// Nothing apart from the answer area (a selection that shows the cards itself).
  none,
}

/// How a round runs. By default: shuffled, each answer confirmed with "Next", played to the end, untimed.
class Pace {
  const Pace({this.inOrder = false, this.autoAdvance = false, this.suddenDeath = false, this.stopwatch = false});

  /// Ask in stack order (from the first card of the range) instead of shuffled, as a chain: a
  /// question never offers the next question's answer as a wrong option, and choices already
  /// offered in the previous question keep their places (see [keepChoicesInPlace]).
  final bool inOrder;

  /// Move on as soon as an answer is given.
  final bool autoAdvance;

  /// End the round at the first mistake or timeout.
  final bool suddenDeath;

  /// Time the whole round (mistakes add a penalty) and keep the best time.
  final bool stopwatch;
}

/// What identifies a question.
class Facts {
  const Facts({required this.target, this.context = const [], required this.solution});

  /// The position asked about.
  final int target;

  /// See [GameMode.context]; empty for modes without one.
  final List<int> context;

  /// The positions a right answer consists of: the target alone, unless [GameMode.solution] says otherwise.
  final List<int> solution;
}

/// A question as asked: its facts and, for multiple choice, the options.
class Question extends Facts {
  const Question({required super.target, super.context, required super.solution, this.choices = const []});

  /// Options for multiple choice; empty for selection answers.
  final List<int> choices;

  Question withChoices(List<int> choices) =>
      Question(target: target, context: context, solution: solution, choices: choices);
}

typedef Describe = String Function(Facts facts, MemorizedStack stack);

class GameMode {
  const GameMode({
    required this.id,
    required this.title,
    required this.description,
    required this.prompt,
    required this.answer,
    required this.question,
    required this.explain,
    required this.distractors,
    this.selectFrom = SelectFrom.range,
    this.hidePositions = false,
    this.revealPositions = false,
    this.pace = const Pace(),
    this.unlisted = false,
    this.targets,
    this.context,
    this.solution,
    this.display,
  });

  final String id;
  final String title;
  final String description;
  final PromptKind prompt;
  final AnswerKind answer;

  /// For selection answers: pick among the positions of the range (shown as numbers) or of the
  /// context (shown as cards).
  final SelectFrom selectFrom;

  final Describe question;

  /// The fact the player should learn, shown after answering: "Position 11 is Q♥".
  final Describe explain;

  /// Never show stack positions (the mode is about card order only)...
  final bool hidePositions;

  /// ...except on the cards once a question is answered.
  final bool revealPositions;

  final Pace pace;

  /// Left out of the menu.
  final bool unlisted;

  /// Positions asked when practising the range. Defaults to all of them.
  final List<int> Function(Range range, MemorizedStack stack)? targets;

  /// Positions shown face up in the prompt, within the range. Being visible, they are never offered
  /// as wrong answers.
  final List<int> Function(int target, Range range, Random random)? context;

  /// Positions that make up a right answer, when that is more than the target.
  final List<int> Function(int target, List<int> context, MemorizedStack stack, Range range, Random random)? solution;

  /// Which position's card is shown at a position: itself, unless the mode deliberately misplaces cards.
  final int Function(int position, Facts facts)? display;

  /// Plausible wrong answers for multiple choice. Must not reveal the answer by their pattern.
  final List<int> Function(Facts facts, MemorizedStack stack) distractors;

  GameMode copyWith({required String id, required String title, required String description, required Pace pace}) =>
      GameMode(
        id: id,
        title: title,
        description: description,
        prompt: prompt,
        answer: answer,
        question: question,
        explain: explain,
        distractors: distractors,
        selectFrom: selectFrom,
        hidePositions: hidePositions,
        revealPositions: revealPositions,
        pace: pace,
        unlisted: unlisted,
        targets: targets,
        context: context,
        solution: solution,
        display: display,
      );

  /// Hints describe a card, so they exist for modes answered with a card.
  bool get offersHints => answer == AnswerKind.card;
}

enum SelectFrom { range, context }

List<int> _around(int target, List<int> deltas) => [for (final d in deltas) target + d];

String _rankAt(int position, MemorizedStack stack) => rankOf(stack.cardAt(position));

String _symbolAt(int position, MemorizedStack stack) => cardSymbol(stack.cardAt(position));

List<int> _sameRank(Facts facts, MemorizedStack stack) => [
  for (final card in stack.cards)
    if (rankOf(card) == _rankAt(facts.target, stack)) stack.positionOf(card),
];

/// "Queens", "Sixes"
String _rankPlural(int position, MemorizedStack stack) {
  final name = rankName(stack.cardAt(position));
  return name.endsWith('x') ? '${name}es' : '${name}s';
}

/// "Position 11 is Q♥"
String _positionFact(Facts facts, MemorizedStack stack) =>
    'Position ${facts.target} is ${_symbolAt(facts.target, stack)}';

/// Places from the shown card to the target, for `ahead` prompts.
int distanceOf(Facts facts) => facts.target - facts.context.first;

/// Longest count asked in the Distance mode.
const _maxDistance = 10;

/// Stretch of the stack shown in Spot the Error: two rows of the 4-column grid.
const _spotWindow = 2 * gridColumns;

/// Also the base of Survival and Speed Run, which differ only in pace.
final _nextCard = GameMode(
  id: 'next-card',
  title: 'Next Card',
  description: 'See a card and name the card that follows it in the stack.',
  prompt: PromptKind.ahead,
  answer: AnswerKind.card,
  hidePositions: true,
  revealPositions: true,
  question: (_, _) => 'Which card comes next?',
  explain: (f, s) => '${_symbolAt(f.context.first, s)} is followed by ${_symbolAt(f.target, s)}',
  // The first card of the range has no predecessor in it, so it is never the answer.
  targets: (range, _) => range.positions.sublist(1),
  context: (target, _, _) => [target - 1],
  // Skipping a card, or naming the card before the shown one.
  distractors: (f, _) => _around(f.target, [1, 2, -2]),
);

final List<GameMode> modes = List.unmodifiable([
  GameMode(
    id: 'number-to-card',
    title: 'Number → Card',
    description: 'See a position and name the card that sits there.',
    prompt: PromptKind.position,
    answer: AnswerKind.card,
    question: (f, _) => 'Which card is at position ${f.target}?',
    explain: _positionFact,
    // Neighbouring cards in the stack are the classic mix-ups.
    distractors: (f, _) => _around(f.target, [-1, 1, -gridColumns, gridColumns]),
  ),
  GameMode(
    id: 'card-to-number',
    title: 'Card → Number',
    description: 'See a card and recall its position in the stack.',
    prompt: PromptKind.card,
    answer: AnswerKind.position,
    question: (_, _) => 'At which position is this card?',
    explain: _positionFact,
    // The other three cards of the same rank: symmetric, so the answer cannot be guessed from the numbers.
    distractors: _sameRank,
  ),
  GameMode(
    id: 'grid',
    title: 'Grid',
    description: 'See four neighbouring cards of the stack, one greyed out, and pick the missing card.',
    prompt: PromptKind.window,
    answer: AnswerKind.card,
    unlisted: true,
    question: (f, _) => 'Which card is missing at position ${f.target}?',
    explain: _positionFact,
    context: (target, range, random) => neighbourhood(target, range, gridColumns, random),
    // The cards just outside the visible window, and the same grid column one row up and down.
    distractors: (f, _) => [
      f.context.first - 1,
      f.context.last + 1,
      ..._around(f.target, [-gridColumns, gridColumns]),
    ],
  ),
  _nextCard,
  GameMode(
    id: 'distance',
    title: 'Distance',
    description: 'See a card and a count, and name the card that many places further on.',
    prompt: PromptKind.ahead,
    answer: AnswerKind.card,
    hidePositions: true,
    revealPositions: true,
    question: (f, _) => 'Which card is ${distanceOf(f)} places after it?',
    explain: (f, s) => '${distanceOf(f)} places after ${_symbolAt(f.context.first, s)} is ${_symbolAt(f.target, s)}',
    // Counts of 2 or more (1 is Next Card), so the first two cards of the range are never the answer.
    targets: (range, _) => range.positions.sublist(min(2, range.length)),
    context: (target, range, random) {
      final longest = min(_maxDistance, target - range.from);
      return [target - (2 + random.nextInt(longest - 1))];
    },
    // Counting one or two places too few or too many.
    distractors: (f, _) => _around(f.target, [-1, 1, -2, 2]),
  ),
  _nextCard.copyWith(
    id: 'survival',
    title: 'Survival',
    description: 'Start at the first card and name every next card. One mistake and the game is over.',
    pace: const Pace(inOrder: true, autoAdvance: true, suddenDeath: true),
  ),
  _nextCard.copyWith(
    id: 'speed-run',
    title: 'Speed Run',
    description: 'Name every card in order, as fast as you can. Each mistake adds 5 seconds.',
    pace: const Pace(inOrder: true, autoAdvance: true, stopwatch: true),
  ),
  GameMode(
    id: 'find-four',
    title: 'Find All Four',
    description: 'See the four cards of a rank, such as the Queens, and tap the positions where they sit.',
    prompt: PromptKind.set,
    answer: AnswerKind.selection,
    selectFrom: SelectFrom.range,
    // One question per rank found in the range, asked through its first card there.
    targets: (range, stack) {
      final seen = <String>{};
      return [
        for (final p in range.positions)
          if (seen.add(_rankAt(p, stack))) p,
      ];
    },
    // Every card of that rank within the range: four when the whole stack is practised.
    solution: (target, _, stack, range, _) => [
      for (final p in range.positions)
        if (_rankAt(p, stack) == _rankAt(target, stack)) p,
    ],
    question: (f, s) {
      if (f.solution.length == 1) return 'Where is the ${rankName(s.cardAt(f.target))}?';
      return 'Where are the ${f.solution.length == 4 ? 'four' : f.solution.length} ${_rankPlural(f.target, s)}?';
    },
    explain: (f, s) => f.solution.length == 1
        ? 'The ${rankName(s.cardAt(f.target))} is at ${f.solution.first}'
        : 'The ${_rankPlural(f.target, s)} are at ${listPositions(f.solution)}',
    distractors: (_, _) => const [],
  ),
  GameMode(
    id: 'spot-the-error',
    title: 'Spot the Error',
    description: 'Two cards in a stretch of the stack have swapped places. Tap both of them.',
    prompt: PromptKind.none,
    answer: AnswerKind.selection,
    selectFrom: SelectFrom.context,
    // Every position once as one of the swapped pair; a swap needs at least two cards.
    targets: (range, _) => range.to > range.from ? range.positions : const [],
    context: (target, range, random) => neighbourhood(target, range, _spotWindow, random),
    // The target and one other card of the stretch, at random.
    solution: (target, context, _, _, random) {
      final others = context.where((p) => p != target).toList();
      return [target, others[random.nextInt(others.length)]]..sort();
    },
    display: (position, f) => position == f.solution[0]
        ? f.solution[1]
        : position == f.solution[1]
        ? f.solution[0]
        : position,
    question: (_, _) => 'Which two cards have swapped places?',
    explain: (f, s) =>
        '${_symbolAt(f.solution[0], s)} belongs at ${f.solution[0]} and ${_symbolAt(f.solution[1], s)} at ${f.solution[1]}',
    distractors: (_, _) => const [],
  ),
]);

GameMode get defaultMode => modes.first;

/// The modes offered in the menu.
List<GameMode> get menuModes => modes.where((mode) => !mode.unlisted).toList();

GameMode? findMode(String? id) {
  for (final mode in modes) {
    if (mode.id == id) return mode;
  }
  return null;
}

/// What a round practises: a memorized deck, within a range of positions.
class Round {
  const Round(this.stack, this.range);

  final MemorizedStack stack;
  final Range range;
}

/// Positions a round of [mode] asks when practising the range.
List<int> questionTargets(GameMode mode, Range range, MemorizedStack stack) =>
    mode.targets?.call(range, stack) ?? range.positions;

/// Whether the given positions are exactly the solution (in any order).
bool isSolution(List<int> given, List<int> solution) =>
    given.length == solution.length && solution.every(given.contains);

/// For questions asked one after another: every choice that was already offered in the previous
/// question stays in its slot, answer or not, so nothing jumps between questions and a card staying
/// put says nothing about the answer. New choices fill the remaining slots in their shuffled order.
List<Question> keepChoicesInPlace(List<Question> questions) {
  final kept = <Question>[];
  for (final question in questions) {
    final previous = kept.isEmpty ? const <int>[] : kept.last.choices;
    final slots = [
      for (var slot = 0; slot < question.choices.length; slot++)
        slot < previous.length && question.choices.contains(previous[slot]) ? previous[slot] : null,
    ];
    final newcomers = question.choices.where((c) => !slots.contains(c)).toList();
    kept.add(question.withChoices([for (final c in slots) c ?? newcomers.removeAt(0)]));
  }
  return kept;
}

/// All questions of a round: shuffled, or a chain in stack order (see [Pace.inOrder]).
List<Question> buildQuestions(GameMode mode, Round round, Random random) {
  final targets = questionTargets(mode, round.range, round.stack);
  if (!mode.pace.inOrder) return [for (final t in shuffled(targets, random)) makeQuestion(mode, t, round, random)];
  // A chain: the next question's answer is never offered as a wrong option now.
  final chain = [
    for (var i = 0; i < targets.length; i++)
      makeQuestion(mode, targets[i], round, random, avoid: targets.sublist(i + 1, min(i + 2, targets.length))),
  ];
  return keepChoicesInPlace(chain);
}

/// Builds the question for [target] when practising the round's range. Wrong choices come from that
/// range too, and from beyond it only when the range is too small to fill four choices. They are
/// never cards shown in the prompt, nor any of the [avoid] positions.
Question makeQuestion(GameMode mode, int target, Round round, Random random, {List<int> avoid = const []}) {
  final context = mode.context?.call(target, round.range, random) ?? const <int>[];
  final solution = mode.solution?.call(target, context, round.stack, round.range, random) ?? [target];
  final facts = Facts(target: target, context: context, solution: solution);
  if (mode.answer == AnswerKind.selection) return Question(target: target, context: context, solution: solution);
  final choices = buildChoices(
    answer: target,
    preferred: mode.distractors(facts, round.stack),
    pool: round.range.positions,
    fallback: allPositions,
    exclude: [...context, ...avoid],
    random: random,
  );
  return Question(target: target, context: context, solution: solution, choices: choices);
}

/// The position whose card is shown at [position] (see [GameMode.display]).
int displayedAt(GameMode mode, int position, Facts facts) => mode.display?.call(position, facts) ?? position;

enum InputStyle {
  type('Type answer'),
  choice('Multiple choice'),
  voice('Voice');

  const InputStyle(this.label);

  final String label;

  static InputStyle? byName(String? name) {
    for (final style in values) {
      if (style.name == name) return style;
    }
    return null;
  }
}
