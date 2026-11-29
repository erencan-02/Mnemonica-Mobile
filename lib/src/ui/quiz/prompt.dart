import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/cards.dart';
import '../../game/modes.dart';
import '../../state/store.dart';
import '../cards.dart';

/// Card sizes for a quiz laid out [width] wide on a screen [height] high: cards fill the width,
/// within sensible limits, and the prompt card grows on tall screens.
class QuizSizes {
  QuizSizes(this.width, {this.height = 0});

  final double width;
  final double height;

  /// A prompt card: two of them and the arrow between fit the width (answers appear next to the
  /// prompt), and on tall screens they grow up to 30% of the height.
  double get promptCard =>
      min(width / 2.6, max(min(width * 0.36, 150.0), height * 0.3 * cardAspectRatio)).clamp(0, 220);

  /// Four cards in a row (window and set prompts).
  double get rowCard => fitWidth(width, 4, gap: 10, max: 110);

  /// Four choice buttons in a row; each button adds padding and a border around its card.
  double get choiceCard => fitWidth(width, 4, gap: 8, extra: choicePadding * 2 + 6, max: 120);
  static const choicePadding = 4.0;

  /// The positions of the range to pick from, eight per row.
  double get rangeCard => fitWidth(width, 8, gap: 4, extra: 8, max: 56);

  /// The cards of a stretch to pick from, four per row.
  double get contextCard => fitWidth(width, 4, gap: 8, extra: 14, max: 90);
}

/// The visual cue of a question. [revealed] shows the answer in place of (or next to) the hidden part.
class PromptView extends StatelessWidget {
  const PromptView({
    super.key,
    required this.mode,
    required this.question,
    required this.revealed,
    required this.sizes,
  });

  final GameMode mode;
  final Facts question;
  final bool revealed;
  final QuizSizes sizes;

  @override
  Widget build(BuildContext context) {
    final card = sizes.promptCard;
    final target = question.target;
    Widget? answer() =>
        revealed ? AnswerFace(asCard: mode.answer == AnswerKind.card, position: target, width: card) : null;

    switch (mode.prompt) {
      case PromptKind.position:
        return _Arrow(
          from: NumberCard(position: target, width: card),
          to: answer(),
          size: card,
        );
      case PromptKind.card:
        return _Arrow(
          from: PlayingCard(position: target, width: card),
          to: answer(),
          size: card,
        );
      case PromptKind.ahead:
        final distance = distanceOf(question);
        final label = distance > 1 ? '+$distance' : null;
        final from = question.context.first;
        if (mode.revealPositions) {
          // Positions appear above both cards once answered.
          return _Arrow(
            from: LabeledCard(position: from, width: card, labelHidden: !revealed),
            to: LabeledCard(position: target, width: card, hidden: !revealed, labelHidden: !revealed),
            label: label,
            size: card,
          );
        }
        return _Arrow(
          from: PlayingCard(position: from, width: card),
          to: revealed ? PlayingCard(position: target, width: card) : HiddenCard(width: card),
          label: label,
          size: card,
        );
      case PromptKind.window:
        return CardGrid(
          positions: question.context,
          gap: 10,
          builder: (p) => LabeledCard(position: p, width: sizes.rowCard, hidden: !revealed && p == target),
        );
      case PromptKind.set:
        // Suit order, so the order of the cards says nothing about their positions.
        final stack = StoreScope.of(context).stack;
        final bySuit = [...question.solution]
          ..sort((a, b) => suitIndex(stack.cardAt(a)).compareTo(suitIndex(stack.cardAt(b))));
        return CardGrid(
          positions: bySuit,
          gap: 10,
          builder: (p) => LabeledCard(position: p, width: sizes.rowCard, labelHidden: !revealed),
        );
      case PromptKind.none:
        return const SizedBox.shrink();
    }
  }
}

/// `from → to`, the layout of single-card prompts, with an optional label on the arrow.
class _Arrow extends StatelessWidget {
  const _Arrow({required this.from, this.to, this.label, required this.size});

  final Widget from;
  final Widget? to;
  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Never wider than the screen, whatever the label.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: size * 0.12,
        children: [
          from,
          if (to case final to?) ...[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label != null)
                  Text(
                    label!,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      fontSize: size * 0.13,
                    ),
                  ),
                Text(
                  '→',
                  style: TextStyle(fontSize: size * 0.24, color: theme.colorScheme.outline, height: 1),
                ),
              ],
            ),
            to,
          ],
        ],
      ),
    );
  }
}
