/// The app's persistent state: settings, statistics and best times, saved on the device as JSON
/// (the same shapes and keys as the web app's localStorage).
library;

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/positions.dart';
import '../core/stacks.dart';
import '../game/modes.dart';
import '../game/quiz.dart';
import '../game/settings.dart';
import '../game/stats.dart';
import 'cues.dart';
import 'voice.dart';

const _settingsKey = 'mnemonica.settings';
const _statsKey = 'mnemonica.stats';
const _recordsKey = 'mnemonica.records';

Object? _decode(String? raw) {
  if (raw == null) return null;
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}

class AppStore extends ChangeNotifier {
  AppStore(this._prefs, {Cues? cues, Voice? voice})
    : cues = cues ?? Cues(),
      voice = voice ?? Voice(),
      _settings = Settings.fromJson(_decode(_prefs.getString(_settingsKey))),
      _stats = parseStats(_decode(_prefs.getString(_statsKey))),
      _records = parseRecords(_decode(_prefs.getString(_recordsKey)));

  static Future<AppStore> load() async => AppStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  final Cues cues;
  final Voice voice;

  Settings _settings;
  Stats _stats;
  Map<String, int> _records;

  Settings get settings => _settings;
  MemorizedStack get stack => _settings.selectedStack;
  Range get range => _settings.range;
  Round get round => Round(stack, range);

  /// The answer style actually used: voice only where the device can listen.
  InputStyle get answerStyle =>
      _settings.answerStyle == InputStyle.voice && !voice.canListen ? InputStyle.choice : _settings.answerStyle;

  /// The current deck's statistics.
  DeckStats get deckStats => _stats[stack.id] ?? const {};

  int? record(String key) => _records[key];

  void updateSettings(Settings Function(Settings current) change) {
    _settings = change(_settings);
    _prefs.setString(_settingsKey, jsonEncode(_settings.toJson()));
    notifyListeners();
  }

  /// Counts an answer in the current deck's statistics and plays its cue.
  void countResult(Result result) {
    _stats = addResult(_stats, stack.id, result);
    _saveStats();
    cue(result.correct ? Cue.correct : Cue.wrong);
  }

  void resetDeckStats() {
    _stats = resetDeck(_stats, stack.id);
    _saveStats();
  }

  void saveRecord(String key, int ms) {
    _records = {..._records, key: ms};
    _prefs.setString(_recordsKey, jsonEncode(_records));
    notifyListeners();
  }

  /// Plays a cue with whichever of sound and vibration is switched on.
  void cue(Cue cue) => cues.play(cue, sound: _settings.sound, vibration: _settings.vibration);

  void _saveStats() {
    _prefs.setString(_statsKey, jsonEncode(statsToJson(_stats)));
    notifyListeners();
  }
}

/// Makes the store available below it; widgets that read it with [StoreScope.of] rebuild on changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// The store without subscribing to changes (for callbacks).
  static AppStore read(BuildContext context) => context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
