import 'package:material_ui/material_ui.dart';

import '../../core/positions.dart';
import '../cards.dart';
import 'page_layout.dart';

/// All 52 positions face down in the 4 × 13 grid; tap a number to turn its card over.
class PositionGridPage extends StatefulWidget {
  const PositionGridPage({super.key});

  @override
  State<PositionGridPage> createState() => _PositionGridPageState();
}

class _PositionGridPageState extends State<PositionGridPage> {
  final _revealed = <int>{};

  @override
  Widget build(BuildContext context) => StudyPage(
    description: 'All 52 positions in the 4 × 13 grid. Tap a number to reveal the card at that position.',
    actions: [
      FilledButton(onPressed: () => setState(() => _revealed.addAll(allPositions)), child: const Text('Reveal all')),
      OutlinedButton(onPressed: () => setState(_revealed.clear), child: const Text('Hide all')),
    ],
    builder: (context, width) {
      final card = fitWidth(width, gridColumns, gap: 12, max: 110);
      return CardGrid(
        positions: allPositions,
        gap: 12,
        builder: (p) => FlipCard(
          position: p,
          width: card,
          flipped: _revealed.contains(p),
          onFlip: () => setState(() => _revealed.contains(p) ? _revealed.remove(p) : _revealed.add(p)),
        ),
      );
    },
  );
}
