import 'package:love_court/data/models/emotional_signal.dart';

/// Output of the PreParser layer.
///
/// DATA FLOW:
/// ConversationMessage[] → PreParser LLM → PreParserResult
///                                          ↓
///                                    ConflictEngine
///
/// Contains all emotional signals extracted from the conversation.
/// This is a structured, judgment-free analysis.
class PreParserResult {
  const PreParserResult({
    required this.signals,
    required this.conversationSummary,
    required this.dominantEmotions,
  });

  /// All detected emotional signals across both parties.
  final List<EmotionalSignal> signals;

  /// A neutral, factual summary of the conversation content.
  final String conversationSummary;

  /// Top emotions detected (e.g., ["frustration", "sadness", "defensiveness"]).
  final List<String> dominantEmotions;

  factory PreParserResult.fromJson(Map<String, dynamic> json) {
    return PreParserResult(
      signals: (json['signals'] as List)
          .map((s) => EmotionalSignal.fromJson(s as Map<String, dynamic>))
          .toList(),
      conversationSummary: json['conversation_summary'] as String,
      dominantEmotions: List<String>.from(json['dominant_emotions'] as List),
    );
  }

  Map<String, dynamic> toJson() => {
        'signals': signals.map((s) => s.toJson()).toList(),
        'conversation_summary': conversationSummary,
        'dominant_emotions': dominantEmotions,
      };
}
