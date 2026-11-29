import 'package:material_ui/material_ui.dart';

import '../../core/positions.dart';
import '../../state/store.dart';
import '../cards.dart';
import 'page_layout.dart';

/// The whole memorized deck in the classic 4 × 13 grid.
class StackPage extends StatelessWidget {
  const StackPage({super.key});

  @override
  Widget build(BuildContext context) {
    final stack = StoreScope.of(context).stack;
    return StudyPage(
      description:
          'The ${stack.name} stack. ${stack.description} '
          'All 52 cards in the classic 4 × 13 grid, read left to right, top to bottom.',
      builder: (context, width) {
        final card = fitWidth(width, gridColumns, gap: 12, max: 110);
        return CardGrid(
          positions: allPositions,
          gap: 12,
          builder: (p) => LabeledCard(position: p, width: card),
        );
      },
    );
  }
}
