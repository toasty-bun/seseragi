import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why dictation could not run, in words fit to show.
const dictationUnavailableMessage =
    'Dictation needs an offline speech pack for your phone\u2019s language. '
    'Add one in your phone\u2019s speech or keyboard settings, then try again.';

/// Turns speech into text, only ever on the device itself.
///
/// Seseragi has no network access, so an implementation must either
/// recognise locally or not run at all; it must never fall back to a
/// recognition service on the internet.
abstract class DictationService {
  /// Whether this platform can dictate on-device. When false the app shows
  /// no microphone button at all.
  bool get isSupported;

  /// Starts listening. [onText] gets the words heard so far (the whole
  /// phrase each time, not just the newest word); [onDone] is called once
  /// when listening has ended; [onError] when it could not start or failed.
  Future<void> start({
    required ValueChanged<String> onText,
    required VoidCallback onDone,
    required ValueChanged<String> onError,
  });

  /// Stops listening; the text heard so far stays.
  Future<void> stop();
}

/// The phone's own recognizer through `speech_to_text`, always asked to
/// recognise on the device (`onDevice`), which makes it fail rather than use
/// the network when it can't.
///
/// Supported on Android and iOS only. The browser version is left out
/// because the web recognizer can't be told to stay on the device, and
/// Windows, Linux and macOS are not reliable yet.
class SpeechDictationService implements DictationService {
  SpeechDictationService({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _ready = false;
  VoidCallback? _onDone;
  ValueChanged<String>? _onError;

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> start({
    required ValueChanged<String> onText,
    required VoidCallback onDone,
    required ValueChanged<String> onError,
  }) async {
    _onDone = onDone;
    _onError = onError;
    if (!_ready) {
      _ready = await _speech.initialize(
        onStatus: (status) {
          if (status == SpeechToText.doneStatus ||
              status == SpeechToText.notListeningStatus) {
            _finish();
          }
        },
        onError: (error) {
          _onError?.call(dictationUnavailableMessage);
          _finish();
        },
      );
    }
    if (!_ready) {
      onError(
        'Dictation is not available. Allow the microphone and speech '
        'recognition for Seseragi in your phone\u2019s settings.',
      );
      onDone();
      return;
    }
    await _speech.listen(
      onResult: (result) => onText(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        onDevice: true,
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  void _finish() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  @override
  Future<void> stop() => _speech.stop();
}
