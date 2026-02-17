import 'package:flutter/foundation.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/emotional_signal.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/interfaces/pre_parser_service.dart';

/// Mock implementation of [PreParserService] for development.
///
/// Simulates LLM pre-parsing by applying simple keyword-based
/// signal detection. This allows full pipeline testing without
/// requiring an API key or network connection.
///
/// Signal types emitted here match the engine's MVP v1 mapping:
/// withdrawal, silence, assumption, mind_reading, past_reference,
/// history_dredging, escalation, raised_voice, aggressive_tone,
/// deflection, sarcasm, unspoken_expectation, dismissal, short_response.
class MockPreParserService implements PreParserService {
  MockPreParserService() {
    _validateSignalTypeCompatibility();
  }

  /// Simulated processing delay to mimic LLM latency.
  static const _simulatedDelay = Duration(milliseconds: 800);

  /// Keep this set aligned with ConflictEngineImpl._signalToArticles keys.
  static const Set<String> _engineSignalTypes = {
    'withdrawal',
    'silence',
    'short_response',
    'dismissal',
    'assumption',
    'mind_reading',
    'emotional_assumption',
    'past_reference',
    'history_dredging',
    'escalation',
    'raised_voice',
    'aggressive_tone',
    'deflection',
    'unspoken_expectation',
    'sarcasm',
  };

  /// Keyword-to-signal mapping for mock detection.
  /// Signal types must match keys in ConflictEngineImpl._signalToArticles.
  static const Map<String, String> _keywordSignals = {
    // Article 1: Response Consideration
    '됐어': 'dismissal',
    '됐고': 'dismissal',
    '그만': 'dismissal',
    '말 섞기 싫': 'dismissal',
    '관심 없어': 'dismissal',
    '알아서 해': 'dismissal',
    'whatever': 'dismissal',
    'fine': 'withdrawal',
    'ok': 'short_response',

    // Article 2: Emotional Confirmation Duty
    '분명': 'assumption',
    '뻔': 'assumption',
    '당연히': 'assumption',
    '너는 원래': 'assumption',
    '너 원래': 'assumption',
    '또 그럴': 'assumption',
    '너 또': 'assumption',
    '일부러': 'assumption',
    '그런 거지': 'assumption',
    'you think': 'assumption',
    'you feel': 'assumption',
    'you always': 'assumption',
    'you never': 'assumption',
    'i know you': 'mind_reading',

    // Article 3: Past Closure
    '맨날': 'past_reference',
    '항상': 'past_reference',
    '또': 'past_reference',
    '예전에도': 'past_reference',
    '지난번에도': 'past_reference',
    '전에도': 'past_reference',
    '그랬잖아': 'past_reference',
    'remember when': 'past_reference',
    'last time': 'past_reference',
    'you said': 'history_dredging',
    'back then': 'history_dredging',

    // Article 4: Expression Temperature Control
    '진짜': 'escalation',
    '미쳤': 'escalation',
    '최악': 'escalation',
    '끝': 'escalation',
    '헤어져': 'escalation',
    '다신': 'escalation',
    '왜 자꾸': 'escalation',
    '이런 식': 'escalation',
    '!!!': 'escalation',
    'shut up': 'escalation',
    'stop': 'raised_voice',
    'enough': 'aggressive_tone',

    // Article 5: Mind-Reading Prohibition
    '비꼬': 'sarcasm',
    '빈정': 'sarcasm',
    '대단하': 'sarcasm',
    '참 잘': 'sarcasm',
    '그래 너 잘': 'sarcasm',
    '그래 네가 다 맞아': 'sarcasm',
    '다 맞아': 'sarcasm',
    '^^': 'sarcasm',
    'lol': 'sarcasm',
    'sure': 'sarcasm',
    'right': 'sarcasm',
    '너도': 'deflection',
    '내가 아니라': 'deflection',
    '그게 아니라': 'deflection',
    '왜 나만': 'deflection',
    '네가 먼저': 'deflection',
    '회피': 'deflection',
    'leave': 'deflection',
    'done': 'deflection',
    'you should know': 'unspoken_expectation',
    'obviously': 'unspoken_expectation',
  };

  @override
  Future<PreParserResult> analyzeConversation(
    List<ConversationMessage> messages,
  ) async {
    await Future<void>.delayed(_simulatedDelay);

    final signals = <EmotionalSignal>[];
    final emotions = <String>{};

    for (final message in messages) {
      final lowerText = message.text.toLowerCase();
      final normalizedText = _normalizeText(lowerText);
      final normalizedNoSpace = normalizedText.replaceAll(' ', '');

      // One signal per type per message (deterministic, avoids duplicate noise).
      final matchedSignalTypeToKey = <String, String>{};
      for (final entry in _keywordSignals.entries) {
        final key = entry.key;
        final signalType = entry.value;

        var isMatch = normalizedText.contains(key);

        // Korean keywords additionally match against no-space normalized text.
        if (!isMatch && _isKoreanKeyword(key)) {
          final compactKey = key.replaceAll(' ', '');
          isMatch = normalizedNoSpace.contains(compactKey);
        }

        // Keep existing English matching behavior.
        if (!isMatch) continue;

        if (matchedSignalTypeToKey.containsKey(signalType)) continue;
        matchedSignalTypeToKey[signalType] = key;

        if (kDebugMode) {
          debugPrint(
            '[MOCK_PREPARSER] role=${message.role.label}, key=$key, signalType=$signalType',
          );
        }
      }

      for (final entry in matchedSignalTypeToKey.entries) {
        final signalType = entry.key;

        // Calculate mock intensity based on punctuation and caps.
        // Intensity 0 is valid - no forced minimum.
        var intensity = 1;
        if (message.text.contains('!')) intensity++;
        if (message.text.contains('!!')) intensity++;
        if (message.text == message.text.toUpperCase() &&
            message.text.length > 3) {
          intensity += 2;
        }

        signals.add(
          EmotionalSignal(
            source: message.role,
            signalType: signalType,
            intensity: intensity,
            description:
                'Detected "$signalType" pattern in ${message.role.label}\'s message.',
            detectedSarcasm: signalType == 'sarcasm',
            detectedDeflection: signalType == 'deflection',
          ),
        );

        emotions.add(signalType);
      }
    }

    // Stable ordering for deterministic tests and snapshots.
    signals.sort((a, b) {
      final intensity = b.intensity.compareTo(a.intensity);
      if (intensity != 0) return intensity;
      final type = a.signalType.compareTo(b.signalType);
      if (type != 0) return type;
      final source = a.source.index.compareTo(b.source.index);
      if (source != 0) return source;
      return a.description.compareTo(b.description);
    });

    final dominantEmotions = emotions.toList()..sort();

    return PreParserResult(
      signals: signals,
      conversationSummary: _generateMockSummary(messages),
      dominantEmotions: dominantEmotions.take(3).toList(),
    );
  }

  String _normalizeText(String text) {
    return text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _isKoreanKeyword(String key) {
    return RegExp(r'[가-힣]').hasMatch(key);
  }

  void _validateSignalTypeCompatibility() {
    final invalidSignalTypes =
        _keywordSignals.values
            .where((signalType) => !_engineSignalTypes.contains(signalType))
            .toSet()
            .toList()
          ..sort();

    if (invalidSignalTypes.isNotEmpty) {
      throw StateError(
        'MockPreParserService has signal types not supported by ConflictEngineImpl: '
        '${invalidSignalTypes.join(', ')}',
      );
    }
  }

  String _generateMockSummary(List<ConversationMessage> messages) {
    if (messages.isEmpty) return 'No conversation to analyze.';

    final partyACount = messages
        .where((m) => m.role == ConversationRole.partyA)
        .length;
    final partyBCount = messages
        .where((m) => m.role == ConversationRole.partyB)
        .length;

    return 'A conversation of ${messages.length} messages '
        '(Party A: $partyACount, Party B: $partyBCount) '
        'was analyzed for emotional signals.';
  }
}
