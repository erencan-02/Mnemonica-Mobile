import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The native permissions voice answers need: without them iOS ends the app when the microphone is used.
void main() {
  test('iOS declares why it uses the microphone and speech recognition', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>NSMicrophoneUsageDescription</key>'));
    expect(plist, contains('<key>NSSpeechRecognitionUsageDescription</key>'));
  });

  test('Android asks for the microphone and can find the speech services', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.RECORD_AUDIO'));
    expect(manifest, contains('android.speech.RecognitionService'));
    expect(manifest, contains('android.intent.action.TTS_SERVICE'));
  });
}
