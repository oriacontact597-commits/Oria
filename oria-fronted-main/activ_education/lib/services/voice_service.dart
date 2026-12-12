import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isInitialized = false;
  bool _isListening = false;
  bool _ttsInitialized = false;
  String _lastError = '';
  String _recognizedText = '';
  Completer<String>? _activeRecognition;

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;
  bool get isTtsAvailable => _ttsInitialized;
  String get lastError => _lastError;

  FlutterTts get tts => _tts;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          debugPrint('VoiceService status: $status');
        },
        onError: (error) {
          _lastError = error.errorMsg;
          _isListening = false;
          final active = _activeRecognition;
          if (active != null && !active.isCompleted) active.complete('');
          debugPrint('VoiceService error: $error');
        },
      );
      if (_isInitialized) {
        await _tts.setLanguage('fr-FR');
        await _tts.setSpeechRate(0.5);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);
        _ttsInitialized = true;
      }
      return _isInitialized;
    } catch (e) {
      debugPrint('VoiceService init error: $e');
      _lastError = e.toString();
      _isInitialized = false;
      return false;
    }
  }

  Future<String> startListening(
      {Duration timeout = const Duration(seconds: 20)}) async {
    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) return '';
    }

    if (_isListening || _speech.isListening) {
      await stopListening();
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (!await _speech.hasPermission) {
      _lastError =
          'Permission micro refusée. Autorise le micro dans les paramètres.';
      return '';
    }

    _isListening = true;
    _recognizedText = '';
    final completion = Completer<String>();
    _activeRecognition = completion;

    try {
      await _speech.listen(
        onResult: (result) {
          _recognizedText = result.recognizedWords;
          if (result.finalResult) {
            _isListening = false;
            if (!completion.isCompleted) completion.complete(_recognizedText);
            _speech.stop();
          }
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: 'fr_FR',
          listenFor: timeout,
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
        ),
      );
    } catch (e) {
      _lastError = e.toString();
      debugPrint('Listening error: $e');
      _isListening = false;
      if (!completion.isCompleted) completion.complete('');
    }
    final recognized = await completion.future
        .timeout(timeout + const Duration(seconds: 2), onTimeout: () async {
      await stopListening();
      return _recognizedText;
    });
    if (identical(_activeRecognition, completion)) _activeRecognition = null;
    return recognized;
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    _isListening = false;
    final active = _activeRecognition;
    if (active != null && !active.isCompleted) active.complete(_recognizedText);
  }

  Future<void> speak(String text) async {
    try {
      if (!_ttsInitialized) {
        await _tts.setLanguage('fr-FR');
        await _tts.setSpeechRate(0.5);
        _ttsInitialized = true;
      }
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS error: $e');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void dispose() {
    _speech.stop();
    _tts.stop();
  }
}
