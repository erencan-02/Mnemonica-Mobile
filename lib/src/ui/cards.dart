/// Playing card widgets. Every card takes its width; the height follows from the card's 240 × 336 shape.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/cards.dart';
import '../state/store.dart';

const cardAspectRatio = 240 / 336;

/// Image of the card back (also the background of numbered cards).
const _back = '2B';

/// A card-shaped frame: rounded corners (as drawn in the card images) and a soft shadow.
class CardFrame extends StatelessWidget {
  const CardFrame({super.key, required this.width, required this.child, this.semanticLabel, this.decoration});

  final double width;
  final Widget child;
  final String? semanticLabel;
  final BoxDecoration? decoration;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.05);
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: Container(
        width: width,
        height: width / cardAspectRatio,
        decoration:
            decoration ??
            BoxDecoration(
              borderRadius: radius,
              boxShadow: const [BoxShadow(color: Color(0x80000000), offset: Offset(1, 1), blurRadius: 3)],
            ),
        child: ClipRRect(borderRadius: radius, child: child),
      ),
    );
  }
}

class _CardImage extends StatelessWidget {
  const _CardImage(this.file);

  final String file;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/cards/$file.png',
    fit: BoxFit.fill,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
  );
}

/// Face of the card at a position of the selected stack.
class PlayingCard extends StatelessWidget {
  const PlayingCard({super.key, required this.position, required this.width});

  final int position;
  final double width;

  @override
  Widget build(BuildContext context) {
    final card = StoreScope.of(context).stack.cardAt(position);
    return CardFrame(width: width, semanticLabel: cardName(card), child: _CardImage(card));
  }
}

/// Large centred text on a card, sized with the card.
class _CardText extends StatelessWidget {
  const _CardText(this.text, {required this.width, required this.color, this.shadow = true});

  final String text;
  final double width;
  final Color color;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      text,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: width * 0.4,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1,
        shadows: shadow
            ? [
                Shadow(
                  color: const Color(0xCC000000),
                  offset: Offset(width * 0.015, width * 0.015),
                  blurRadius: width * 0.03,
                ),
              ]
            : null,
      ),
    ),
  );
}

/// Card back with a position number on it.
class NumberCard extends StatelessWidget {
  const NumberCard({super.key, required this.position, required this.width});

  final int position;
  final double width;

  @override
  Widget build(BuildContext context) => CardFrame(
    width: width,
    semanticLabel: 'Position $position',
    child: Stack(
      fit: StackFit.expand,
      children: [
        const _CardImage(_back),
        _CardText('$position', width: width, color: const Color(0xFF4169E1)),
      ],
    ),
  );
}

/// Greyed-out placeholder for a card the player has to recall.
class HiddenCard extends StatelessWidget {
  const HiddenCard({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CardFrame(
      width: width,
      semanticLabel: 'Hidden card',
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(width * 0.05),
        border: Border.all(color: scheme.outline, width: 2),
      ),
      child: _CardText('?', width: width, color: scheme.outline, shadow: false),
    );
  }
}

/// A position shown the way answers of a mode look: a card face, or a numbered card back.
class AnswerFace extends StatelessWidget {
  const AnswerFace({super.key, required this.asCard, required this.position, required this.width});

  final bool asCard;
  final int position;
  final double width;

  @override
  Widget build(BuildContext context) =>
      asCard ? PlayingCard(position: position, width: width) : NumberCard(position: position, width: width);
}

/// A card with its stack position printed above it, as in the study grid. With [labelHidden] the
/// position is not shown yet, but its space is kept, so revealing it later moves nothing.
class LabeledCard extends StatelessWidget {
  const LabeledCard({
    super.key,
    required this.position,
    required this.width,
    this.caption,
    this.hidden = false,
    this.labelHidden = false,
  });

  final int position;
  final double width;

  /// What is printed above the card; its own position by default.
  final int? caption;
  final bool hidden;
  final bool labelHidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Visibility.maintain(
          visible: !labelHidden,
          child: Text(
            '${caption ?? position}',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 4),
        hidden ? HiddenCard(width: width) : PlayingCard(position: position, width: width),
      ],
    );
  }
}

/// Card back with its position that turns over to the card face when tapped.
class FlipCard extends StatelessWidget {
  const FlipCard({super.key, required this.position, required this.width, required this.flipped, required this.onFlip});

  final int position;
  final double width;
  final bool flipped;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onFlip,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: flipped ? pi : 0),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      builder: (context, angle, _) {
        final showFace = angle > pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(showFace ? angle - pi : angle),
          child: showFace
              ? PlayingCard(position: position, width: width)
              : NumberCard(position: position, width: width),
        );
      },
    ),
  );
}

/// Cards in rows of [columns] (4, as in the study grid), each built by [builder].
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.positions, required this.builder, this.columns = 4, this.gap = 8});

  final List<int> positions;
  final Widget Function(int position) builder;
  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    // A short last row starts at the left, as in the study grid.
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: gap,
    children: [
      for (var row = 0; row < positions.length; row += columns)
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: gap,
          children: [for (final p in positions.skip(row).take(columns)) builder(p)],
        ),
    ],
  );
}

/// Width of each of [count] cards in a row of [available] width, with [gap] between and [extra]
/// around each (padding and borders), at most [max].
double fitWidth(double available, int count, {double gap = 8, double extra = 0, double max = double.infinity}) =>
    min(max, (available - gap * (count - 1)) / count - extra);
