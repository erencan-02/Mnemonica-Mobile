/// Speaking questions aloud and listening for spoken answers, with the device's own speech services
/// (on iOS recognition can run on the device).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why listening produced no transcript.
enum ListenError {
  /// No speech recognition on this device, or permission was refused.
  unavailable,

  /// Nothing was heard.
  silence,
}

class Voice {
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  bool _ttsReady = false;

  /// Whether the platform has speech recognition. Microphone and speech permissions are asked for
  /// only when the Voice answer style is first used, not at start.
  bool get canListen =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android;

  /// Reads text aloud and completes when done.
  Future<void> speak(String text) async {
    try {
      if (!_ttsReady) {
        _ttsReady = true;
        await _tts.awaitSpeakCompletion(true);
        await _tts.setLanguage('en-US');
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Questions are on screen too.
    }
  }

  /// Listens for one answer (asking for permissions the first time) and returns what was said.
  /// Throws a [ListenError] when there is no transcript.
  Future<String> listen() async {
    final done = Completer<String>();
    void fail(ListenError error) {
      if (!done.isCompleted) done.completeError(error);
    }

    final ready = _speech.isAvailable || await _speech.initialize(onError: (_) => fail(ListenError.silence));
    if (!ready) throw ListenError.unavailable;
    // Listening ends without a final result when nothing was said.
    _speech.statusListener = (status) {
      if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
        Future<void>.delayed(const Duration(milliseconds: 400), () => fail(ListenError.silence));
      }
    };
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.confirmation,
        partialResults: false,
        cancelOnError: true,
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_US',
      ),
      onResult: (result) {
        if (result.finalResult && !done.isCompleted) done.complete(result.recognizedWords);
      },
    );
    return done.future.timeout(const Duration(seconds: 12), onTimeout: () => throw ListenError.silence);
  }

  Future<void> stop() async {
    await _tts.stop();
    if (_speech.isListening) await _speech.cancel();
  }
}
