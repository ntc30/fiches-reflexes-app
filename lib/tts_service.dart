import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Converts Markdown into clean, natural French text suitable for Text-to-Speech.
String markdownToSpeechText(String md) {
  var text = md;
  // Remove fenced code blocks
  text = text.replaceAll(RegExp(r'```[\s\S]*?```'), ' ');
  // Remove video links completely
  text = text.replaceAll(
    RegExp(r'^.*\]\([^)\s]+\.(?:mp4|m4v|mov|webm)\).*$',
        multiLine: true, caseSensitive: false),
    ' ',
  );
  // Replace Markdown links [label](url) with just label
  text = text.replaceAllMapped(
    RegExp(r'\[([^\]]+)\]\([^)]+\)'),
    (m) => m[1] ?? '',
  );
  // Remove raw URLs
  text = text.replaceAll(RegExp(r'https?://\S+'), ' ');
  // Replace <br> with pause
  text = text.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '. ');
  // Drop Markdown table separator lines (|---|---|)
  text = text.replaceAll(RegExp(r'^[\s|:\-]+$', multiLine: true), ' ');
  // Replace table pipes and formatting markers with natural pauses
  text = text.replaceAll('|', ', ');
  text = text.replaceAll(RegExp(r'^[#>\-*+]+\s*', multiLine: true), '');
  text = text.replaceAll(RegExp(r'[*_`~]'), '');
  // Remove most emoji / pictograph symbols for smoother French TTS reading
  text = text.replaceAll(
    RegExp(
      r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
      unicode: true,
    ),
    '',
  );
  // Normalize whitespace & punctuation
  text = text.replaceAll(RegExp(r'\s*,\s*,+'), ',');
  text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
  text = text.replaceAll(RegExp(r'\n{2,}'), '. ');
  text = text.replaceAll('\n', '. ');
  text = text.replaceAll(RegExp(r'\.\s*\.+'), '.');
  return text.trim();
}

class TtsService {
  final FlutterTts _tts = FlutterTts();
  final isSpeaking = ValueNotifier<bool>(false);
  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    await _tts.setLanguage('fr-FR');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() => isSpeaking.value = true);
    _tts.setCompletionHandler(() => isSpeaking.value = false);
    _tts.setCancelHandler(() => isSpeaking.value = false);
    _tts.setErrorHandler((_) => isSpeaking.value = false);
  }

  Future<bool> speakMarkdown(String md) async {
    final clean = markdownToSpeechText(md);
    if (clean.isEmpty) return false;
    try {
      await _ensureInit();
      await _tts.stop();
      final res = await _tts.speak(clean);
      isSpeaking.value = res == 1 || res == null;
      return true;
    } catch (_) {
      isSpeaking.value = false;
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    isSpeaking.value = false;
  }

  void dispose() {
    stop();
    isSpeaking.dispose();
  }
}
