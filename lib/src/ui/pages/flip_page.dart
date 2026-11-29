import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/store.dart';
import '../cards.dart';

/// Flash cards through the practised range: tap turns the card over, swiping throws it off to the
/// side and brings in the next (left) or previous (right) position, wrapping around.
class FlipPage extends StatefulWidget {
  const FlipPage({super.key});

  @override
  State<FlipPage> createState() => _FlipPageState();
}

/// How far (as a share of the screen width) a card must be dragged to be swiped away.
const _swipeShare = 0.22;

class _FlipPageState extends State<FlipPage> with SingleTickerProviderStateMixin {
  int _index = 0;
  bool _flipped = false;
  double _dragX = 0;

  /// Animates the card back to the middle, or off the screen.
  late final _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
  Animation<double>? _flight;

  @override
  void initState() {
    super.initState();
    _fly.addListener(() => setState(() => _dragX = _flight!.value));
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  Future<void> _animateTo(double x) async {
    _flight = Tween(begin: _dragX, end: x).animate(CurvedAnimation(parent: _fly, curve: Curves.easeOut));
    await _fly.forward(from: 0);
  }

  /// Throws the card off towards [direction] (-1 left: next card, 1 right: previous), then shows
  /// the following one, number side up.
  Future<void> _move(int direction, int count, double screenWidth) async {
    if (_fly.isAnimating) return;
    HapticFeedback.selectionClick();
    await _animateTo(direction * screenWidth * 1.3);
    setState(() {
      _index = (_index - direction + count) % count;
      _flipped = false;
      _dragX = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final positions = StoreScope.of(context).range.positions;
    final index = _index % positions.length;
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screen = constraints.maxWidth;
          final card = min(min(screen * 0.62, 280.0), (constraints.maxHeight - 190) * cardAspectRatio);
          return Column(
            children: [
              const SizedBox(height: 16),
              Text('${index + 1} of ${positions.length}', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (details) {
                    if (!_fly.isAnimating) setState(() => _dragX += details.delta.dx);
                  },
                  onHorizontalDragEnd: (details) {
                    final fast = details.primaryVelocity != null && details.primaryVelocity!.abs() > 700;
                    if (_dragX.abs() > screen * _swipeShare || (fast && _dragX.abs() > 20)) {
                      _move(_dragX < 0 ? -1 : 1, positions.length, screen);
                    } else {
                      _animateTo(0);
                    }
                  },
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(_dragX, 0),
                      child: Transform.rotate(
                        angle: _dragX / screen * 0.4,
                        child: FlipCard(
                          key: ValueKey(positions[index]),
                          position: positions[index],
                          width: card,
                          flipped: _flipped,
                          onFlip: () => setState(() => _flipped = !_flipped),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _move(1, positions.length, screen),
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Previous'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _move(-1, positions.length, screen),
                    icon: const Icon(Icons.chevron_right),
                    iconAlignment: IconAlignment.end,
                    label: const Text('Next'),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Text(
                  'Tap the card to turn it over. Swipe to move through the stack.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
