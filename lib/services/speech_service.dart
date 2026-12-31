import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Arabic Speech-to-Text service wrapping Android's native SpeechRecognizer
/// with dialect selection support (ar_EG, ar_SA, ar_AE, ar_JO, ar_MA, ar_IQ, ar).
class SpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  List<LocaleName> _locales = const [];
  String _lastError = '';

  bool get isInitialized => _initialized;
  bool get isListening => _speech.isListening;
  String get lastError => _lastError;
  List<LocaleName> get locales => _locales;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    try {
      _initialized = await _speech.initialize(
        onStatus: (status) => onStatus?.call(status),
        onError: (SpeechRecognitionError err) {
          _lastError = err.errorMsg;
          onError?.call(err.errorMsg);
        },
        debugLogging: false,
      );
      if (_initialized) {
        _locales = await _speech.locales();
      }
      return _initialized;
    } catch (e) {
      _lastError = e.toString();
      _initialized = false;
      return false;
    }
  }

  /// Picks the closest matching Arabic locale installed on the user's phone
  String resolveArabicLocale(String preferredLocaleId) {
    if (_locales.isEmpty) return preferredLocaleId;
    final normPref = preferredLocaleId.replaceAll('-', '_').toLowerCase();
    for (final loc in _locales) {
      if (loc.localeId.replaceAll('-', '_').toLowerCase() == normPref) {
        return loc.localeId;
      }
    }
    // Fallback to any Arabic locale on device
    for (final loc in _locales) {
      if (loc.localeId.toLowerCase().startsWith('ar')) {
        return loc.localeId;
      }
    }
    return preferredLocaleId;
  }

  Future<bool> startListening({
    required String localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    if (!_initialized) {
      final ok = await initialize(onStatus: onStatus, onError: onError);
      if (!ok) return false;
    }

    final resolved = resolveArabicLocale(localeId);
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult res) {
          onResult(res.recognizedWords, res.finalResult);
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 4),
          localeId: resolved,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
      return true;
    } catch (e) {
      _lastError = e.toString();
      onError?.call(_lastError);
      return false;
    }
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<void> cancelListening() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}
