import 'package:material_ui/material_ui.dart';

import '../../core/stacks.dart';
import '../../game/modes.dart';
import '../../state/store.dart';
import '../quiz/quiz_view.dart';
import '../settings_sheet.dart';

/// Plays a mode with the current settings. Any change to the settings starts a new round.
class PlayPage extends StatelessWidget {
  const PlayPage({super.key, required this.mode});

  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final settings = store.settings;
    final stack = store.stack, range = store.range, style = store.answerStyle, timeLimit = settings.timeLimit;
    final badges = [
      if (stack != defaultStack) stack.name,
      if (!range.isFull) 'Cards ${range.from}–${range.to}',
      if (timeLimit != null) '${timeLimit}s per question',
    ];
    return Scaffold(
      appBar: AppBar(title: Text(mode.title), actions: const [SettingsButton()]),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (badges.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (final badge in badges) Chip(label: Text(badge), visualDensity: VisualDensity.compact),
                  ],
                ),
              ),
            Expanded(
              child: QuizView(
                key: ValueKey('${mode.id}-${stack.id}-${range.from}-${range.to}-${style.name}-$timeLimit'),
                mode: mode,
                round: Round(stack, range),
                style: style,
                timeLimit: timeLimit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
