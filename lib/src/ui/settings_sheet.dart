/// Settings, in a sheet that slides up from the gear button. Changes are saved immediately.
library;

import 'package:material_ui/material_ui.dart';

import '../core/cards.dart';
import '../core/positions.dart';
import '../core/stacks.dart';
import '../game/modes.dart';
import '../game/settings.dart';
import '../state/cues.dart';
import '../state/store.dart';
import 'cards.dart';

/// The gear in the top bar.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Settings',
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _SettingsSheet(),
    ),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final settings = store.settings;
    final stack = store.stack;
    final range = store.range;
    void update(Settings Function(Settings s) change) => store.updateSettings(change);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text('Settings', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _Section(
            title: 'Memorized deck',
            description: stack.description,
            control: DropdownButton<String>(
              value: stack.id,
              underline: const SizedBox.shrink(),
              items: [for (final s in stacks) DropdownMenuItem(value: s.id, child: Text(s.name))],
              onChanged: (id) => update((s) => s.copyWith(stack: id)),
            ),
            details: Row(
              spacing: 8,
              children: [
                for (final p in [1, 2, 3, 4]) PlayingCard(position: p, width: 44),
                Text('…', style: theme.textTheme.titleLarge),
              ],
            ),
          ),
          _Section(
            title: 'Answer style',
            description: settings.answerStyle == InputStyle.voice
                ? 'Questions are read aloud and you answer out loud, using the phone\'s speech recognition.'
                : 'Pick one of four cards, type the card or number, or answer out loud.',
            details: SegmentedButton<InputStyle>(
              showSelectedIcon: false,
              segments: [
                for (final style in [InputStyle.choice, InputStyle.type, if (store.voice.canListen) InputStyle.voice])
                  ButtonSegment(
                    value: style,
                    label: Text(style.label, textAlign: TextAlign.center),
                  ),
              ],
              selected: {store.answerStyle},
              onSelectionChanged: (selected) => update((s) => s.copyWith(answerStyle: selected.single)),
            ),
          ),
          _Toggle(
            title: 'Card range',
            description: 'Only practise part of the stack: 1–10 to learn it step by step, then 11–20, and so on.',
            value: settings.limitEnabled,
            onChanged: (on) => update((s) => s.copyWith(limitEnabled: on)),
            details: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RangeSlider(
                  values: RangeValues(range.from.toDouble(), range.to.toDouble()),
                  min: 1,
                  max: stackSize.toDouble(),
                  divisions: stackSize - 1,
                  labels: RangeLabels('${range.from}', '${range.to}'),
                  onChanged: (values) =>
                      update((s) => s.copyWith(start: values.start.round(), limit: values.end.round())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _RangeEnd(label: 'From ${range.from}', position: range.from),
                    Text('${range.length} cards', style: theme.textTheme.bodySmall),
                    _RangeEnd(label: 'To ${range.to}', position: range.to),
                  ],
                ),
              ],
            ),
          ),
          _Toggle(
            title: 'Timer',
            description: 'A question not answered in time counts as wrong, and the next one starts.',
            value: settings.timerEnabled,
            onChanged: (on) => update((s) => s.copyWith(timerEnabled: on)),
            details: Row(
              children: [
                const Expanded(child: Text('Seconds per question')),
                IconButton.outlined(
                  onPressed: settings.timerSeconds > timerMin
                      ? () => update((s) => s.copyWith(timerSeconds: s.timerSeconds - 1))
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    '${settings.timerSeconds}s',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton.outlined(
                  onPressed: settings.timerSeconds < timerMax
                      ? () => update((s) => s.copyWith(timerSeconds: s.timerSeconds + 1))
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          _Toggle(
            title: 'Sound',
            description: "A tone for right and wrong answers, and a tick in the timer's last 3 seconds.",
            value: settings.sound,
            onChanged: (on) {
              update((s) => s.copyWith(sound: on));
              if (on) store.cues.play(Cue.correct, sound: true, vibration: false);
            },
          ),
          _Toggle(
            title: 'Vibration',
            description: 'The same cues as short vibrations.',
            value: settings.vibration,
            onChanged: (on) {
              update((s) => s.copyWith(vibration: on));
              if (on) store.cues.play(Cue.correct, sound: false, vibration: true);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Changing a setting during a game starts a new round.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ],
      ),
    );
  }
}

/// A titled setting: description, an optional control on the right, and details below.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.description, this.control, this.details});

  final String title;
  final String description;
  final Widget? control;
  final Widget? details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              ?control,
            ],
          ),
          ?details,
        ],
      ),
    );
  }
}

/// An on/off setting; its details are shown only while it is on.
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.details,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? details;

  @override
  Widget build(BuildContext context) => _Section(
    title: title,
    description: description,
    control: Switch(value: value, onChanged: onChanged),
    details: AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: value && details != null ? details! : const SizedBox(width: double.infinity),
    ),
  );
}

/// One end of the card range, with its card.
class _RangeEnd extends StatelessWidget {
  const _RangeEnd({required this.label, required this.position});

  final String label;
  final int position;

  @override
  Widget build(BuildContext context) {
    final card = StoreScope.of(context).stack.cardAt(position);
    return Row(
      spacing: 6,
      children: [
        PlayingCard(position: position, width: 30),
        Text('$label · ${cardSymbol(card)}'),
      ],
    );
  }
}
