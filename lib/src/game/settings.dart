/// User preferences and what they select. Stored as JSON; anything missing or invalid falls back
/// to its default.
library;

import '../core/positions.dart';
import '../core/stacks.dart';
import 'modes.dart';

/// Allowed answer time per question, in seconds.
const timerMin = 1;
const timerMax = 300;

class Settings {
  const Settings({
    this.stack = 'mnemonica',
    this.answerStyle = InputStyle.choice,
    this.limitEnabled = false,
    this.start = 1,
    this.limit = 10,
    this.timerEnabled = false,
    this.timerSeconds = 10,
    this.sound = false,
    this.vibration = false,
  });

  /// Id of the memorized deck being practised.
  final String stack;

  /// Type the answer, pick it from four choices, or say it.
  final InputStyle answerStyle;

  /// Practise only positions [start]..[limit] of the stack.
  final bool limitEnabled;
  final int start;
  final int limit;

  /// Give up to [timerSeconds] per question; unanswered questions count as wrong.
  final bool timerEnabled;
  final int timerSeconds;

  /// Tones for right and wrong answers and the timer's last seconds.
  final bool sound;

  /// The same cues as vibrations.
  final bool vibration;

  static const defaults = Settings();

  /// Reads stored settings, falling back to the default for anything missing or invalid.
  factory Settings.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    T pick<T>(String key, T fallback, bool Function(T value) valid) {
      final value = map[key];
      return value is T && valid(value) ? value : fallback;
    }

    bool any(Object? _) => true;
    const d = defaults;
    return Settings(
      stack: pick<String>('stack', d.stack, (v) => findStack(v) != null),
      answerStyle: InputStyle.byName(pick<String?>('answerStyle', null, any)) ?? d.answerStyle,
      limitEnabled: pick<bool>('limitEnabled', d.limitEnabled, any),
      start: pick<int>('start', d.start, isPosition),
      limit: pick<int>('limit', d.limit, isPosition),
      timerEnabled: pick<bool>('timerEnabled', d.timerEnabled, any),
      timerSeconds: pick<int>('timerSeconds', d.timerSeconds, (v) => v >= timerMin && v <= timerMax),
      sound: pick<bool>('sound', d.sound, any),
      vibration: pick<bool>('vibration', d.vibration, any),
    );
  }

  Map<String, Object> toJson() => {
    'stack': stack,
    'answerStyle': answerStyle.name,
    'limitEnabled': limitEnabled,
    'start': start,
    'limit': limit,
    'timerEnabled': timerEnabled,
    'timerSeconds': timerSeconds,
    'sound': sound,
    'vibration': vibration,
  };

  Settings copyWith({
    String? stack,
    InputStyle? answerStyle,
    bool? limitEnabled,
    int? start,
    int? limit,
    bool? timerEnabled,
    int? timerSeconds,
    bool? sound,
    bool? vibration,
  }) => Settings(
    stack: stack ?? this.stack,
    answerStyle: answerStyle ?? this.answerStyle,
    limitEnabled: limitEnabled ?? this.limitEnabled,
    start: start ?? this.start,
    limit: limit ?? this.limit,
    timerEnabled: timerEnabled ?? this.timerEnabled,
    timerSeconds: timerSeconds ?? this.timerSeconds,
    sound: sound ?? this.sound,
    vibration: vibration ?? this.vibration,
  );

  /// The positions the quizzes ask about: the whole stack, or the configured range (either order).
  Range get range => limitEnabled ? Range(start < limit ? start : limit, start < limit ? limit : start) : Range.full;

  MemorizedStack get selectedStack => findStack(stack) ?? defaultStack;

  /// Seconds per question, or null without a timer.
  int? get timeLimit => timerEnabled ? timerSeconds : null;
}

/// Best stopwatch times in ms. Only runs with the same mode, deck, range and answer style are comparable.
String recordKey(GameMode mode, Round round, InputStyle style) =>
    '${mode.id}:${round.stack.id}:${round.range.from}-${round.range.to}:${style.name}';

/// Reads stored records, dropping anything malformed.
Map<String, int> parseRecords(Object? json) => {
  if (json is Map)
    for (final MapEntry(:key, :value) in json.entries)
      if (key is String && value is num && value > 0) key: value.round(),
};
