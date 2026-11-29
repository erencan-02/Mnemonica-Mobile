/// The ways to answer a question. [answerWidget] picks one for a mode and answer style.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/speech.dart';
import '../../game/modes.dart';
import '../../game/quiz.dart';
import '../../state/store.dart';
import '../../state/voice.dart';
import '../cards.dart';
import '../theme.dart';
import 'prompt.dart';

/// What every answer widget gets.
class AnswerProps {
  const AnswerProps({
    required this.mode,
    required this.question,
    required this.range,
    required this.result,
    required this.onAnswer,
    required this.sizes,
  });

  final GameMode mode;
  final Question question;
  final List<int> range;

  /// Set once the question has been answered.
  final Result? result;

  /// The positions given: one for most modes, several for selections.
  final void Function(List<int> given) onAnswer;
  final QuizSizes sizes;
}

/// How a question is answered: by selecting, for selection modes; otherwise in the chosen answer style.
Widget answerWidget(AnswerProps props, InputStyle style, {Key? key}) {
  if (props.mode.answer == AnswerKind.selection) return SelectionAnswer(props: props, key: key);
  return switch (style) {
    InputStyle.choice => ChoiceAnswer(props: props, key: key),
    InputStyle.type => TypedAnswer(props: props, key: key),
    InputStyle.voice => VoiceAnswer(props: props, key: key),
  };
}

/// Border colour of an option once answered: green for the solution, red for a wrong pick.
Color? _verdictColor(Result? result, int position, {required bool picked}) {
  if (result == null) return null;
  if (result.solution.contains(position)) return Tone.success;
  if (picked) return Tone.danger;
  return null;
}

/// A tappable card with a coloured outline.
class _Option extends StatelessWidget {
  const _Option({
    required this.child,
    required this.onTap,
    this.outline,
    this.fill,
    this.dimmed = false,
    this.padding = 4,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? outline;
  final Color? fill;
  final bool dimmed;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return AnimatedOpacity(
      opacity: dimmed ? 0.45 : 1,
      duration: const Duration(milliseconds: 150),
      child: Material(
        color: fill ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: outline ?? Colors.transparent, width: 3),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(padding: EdgeInsets.all(padding), child: child),
        ),
      ),
    );
  }
}

/// Four visual options in a row.
class ChoiceAnswer extends StatelessWidget {
  const ChoiceAnswer({super.key, required this.props});

  final AnswerProps props;

  @override
  Widget build(BuildContext context) {
    final AnswerProps(:mode, :question, :result, :sizes) = props;
    final width = sizes.choiceCard;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        for (final position in question.choices)
          _Option(
            onTap: result == null ? () => props.onAnswer([position]) : null,
            padding: QuizSizes.choicePadding,
            outline: _verdictColor(result, position, picked: result?.given?.contains(position) ?? false),
            dimmed:
                result != null && !result.solution.contains(position) && !(result.given?.contains(position) ?? false),
            child: mode.revealPositions && mode.answer == AnswerKind.card
                ? LabeledCard(position: position, width: width, labelHidden: result == null)
                : AnswerFace(asCard: mode.answer == AnswerKind.card, position: position, width: width),
          ),
      ],
    );
  }
}

/// Free text input, parsed leniently for the answer kind.
class TypedAnswer extends StatefulWidget {
  const TypedAnswer({super.key, required this.props});

  final AnswerProps props;

  @override
  State<TypedAnswer> createState() => _TypedAnswerState();
}

class _TypedAnswerState extends State<TypedAnswer> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final kind = widget.props.mode.answer;
    final position = kind.parse(_text.text, StoreScope.read(context).stack);
    setState(() => _invalid = position == null);
    if (position != null) widget.props.onAnswer([position]);
  }

  @override
  Widget build(BuildContext context) {
    final AnswerProps(:mode, :result) = widget.props;
    final kind = mode.answer;
    final outline = result == null ? null : (result.correct ? Tone.success : Tone.danger);
    return SizedBox(
      width: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  autofocus: true,
                  enabled: result == null,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: kind == AnswerKind.position ? TextInputType.number : TextInputType.text,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 20),
                  decoration: InputDecoration(
                    hintText: kind.placeholder,
                    isDense: true,
                    border: const OutlineInputBorder(),
                    disabledBorder: outline == null
                        ? null
                        : OutlineInputBorder(borderSide: BorderSide(color: outline, width: 2)),
                  ),
                  onChanged: (_) => setState(() => _invalid = false),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              if (result == null)
                ListenableBuilder(
                  listenable: _text,
                  builder: (context, _) =>
                      FilledButton(onPressed: _text.text.trim().isEmpty ? null : _submit, child: const Text('Submit')),
                ),
            ],
          ),
          if (_invalid) Text(kind.invalidHint, style: const TextStyle(color: Tone.danger)),
        ],
      ),
    );
  }
}

/// Tap the positions that make up the answer; it is checked as soon as enough are picked (a second
/// tap unpicks). Picks from the numbered positions of the range, or from the cards of the context as shown.
class SelectionAnswer extends StatefulWidget {
  const SelectionAnswer({super.key, required this.props});

  final AnswerProps props;

  @override
  State<SelectionAnswer> createState() => _SelectionAnswerState();
}

class _SelectionAnswerState extends State<SelectionAnswer> {
  final _picked = <int>[];

  void _toggle(int position) {
    setState(() => _picked.contains(position) ? _picked.remove(position) : _picked.add(position));
    if (_picked.length == widget.props.question.solution.length) widget.props.onAnswer([..._picked]);
  }

  @override
  Widget build(BuildContext context) {
    final AnswerProps(:mode, :question, :result, :range, :sizes) = widget.props;
    final fromContext = mode.selectFrom == SelectFrom.context;
    final options = fromContext ? question.context : range;
    final primary = Theme.of(context).colorScheme.primary;

    Widget face(int position) {
      // Cards as shown (e.g. with two swapped); once answered, back in their right places.
      if (fromContext) {
        return LabeledCard(
          position: result != null ? position : displayedAt(mode, position, question),
          caption: position,
          width: sizes.contextCard,
        );
      }
      // The numbered grid; once answered, the solution's cards turn face up.
      return result != null && question.solution.contains(position)
          ? PlayingCard(position: position, width: sizes.rangeCard)
          : NumberCard(position: position, width: sizes.rangeCard);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Visibility.maintain(
          visible: result == null,
          child: Text(
            '${_picked.length} of ${question.solution.length} picked',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
        CardGrid(
          positions: options,
          columns: fromContext ? 4 : 8,
          gap: fromContext ? 8 : 4,
          builder: (position) {
            final picked = _picked.contains(position);
            return _Option(
              padding: fromContext ? 4 : 1,
              onTap: result == null ? () => _toggle(position) : null,
              outline: _verdictColor(result, position, picked: picked) ?? (picked ? primary : null),
              fill: picked && result == null ? primary.withValues(alpha: 0.15) : null,
              child: face(position),
            );
          },
        ),
      ],
    );
  }
}

/// The question is read aloud and the answer spoken: listening starts by itself, with a button to try again.
class VoiceAnswer extends StatefulWidget {
  const VoiceAnswer({super.key, required this.props});

  final AnswerProps props;

  @override
  State<VoiceAnswer> createState() => _VoiceAnswerState();
}

enum _VoiceStatus { speaking, listening, misheard, silent, unavailable }

class _VoiceAnswerState extends State<VoiceAnswer> {
  _VoiceStatus _status = _VoiceStatus.speaking;
  String _heard = '';
  late Voice _voice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _voice = StoreScope.read(context).voice;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  @override
  void dispose() {
    _voice.stop();
    super.dispose();
  }

  Future<void> _ask() async {
    final store = StoreScope.read(context);
    final AnswerProps(:mode, :question) = widget.props;
    setState(() => _status = _VoiceStatus.speaking);
    await _voice.speak(toSpeech(mode.question(question, store.stack)));
    await _listen();
  }

  Future<void> _listen() async {
    if (!mounted || widget.props.result != null) return;
    setState(() => _status = _VoiceStatus.listening);
    try {
      final transcript = await _voice.listen();
      if (!mounted || widget.props.result != null) return;
      final position = widget.props.mode.answer.hear(transcript, StoreScope.read(context).stack);
      if (position != null) {
        widget.props.onAnswer([position]);
      } else {
        setState(() {
          _heard = transcript;
          _status = _VoiceStatus.misheard;
        });
      }
    } on ListenError catch (error) {
      if (!mounted) return;
      setState(() => _status = error == ListenError.unavailable ? _VoiceStatus.unavailable : _VoiceStatus.silent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final props = widget.props;
    if (props.result != null) return const SizedBox.shrink();
    final sayLike = props.mode.answer.sayLike;
    final (icon, text) = switch (_status) {
      _VoiceStatus.speaking => (Icons.volume_up, 'Reading the question…'),
      _VoiceStatus.listening => (Icons.mic, 'Listening… say e.g. $sayLike'),
      _VoiceStatus.misheard => (Icons.hearing, 'Heard "$_heard". Say e.g. $sayLike'),
      _VoiceStatus.silent => (Icons.mic_off, "Didn't hear an answer."),
      _VoiceStatus.unavailable => (
        Icons.mic_off,
        'Speech recognition is not available. Allow the microphone and speech recognition in the Settings app, or choose another answer style.',
      ),
    };
    final listening = _status == _VoiceStatus.listening;
    return SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(icon, color: listening ? Tone.danger : null),
              Flexible(child: Text(text, textAlign: TextAlign.center)),
            ],
          ),
          if (!listening && _status != _VoiceStatus.speaking)
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(onPressed: _listen, icon: const Icon(Icons.mic), label: const Text('Answer')),
                OutlinedButton.icon(
                  onPressed: _ask,
                  icon: const Icon(Icons.replay),
                  label: const Text('Repeat question'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
