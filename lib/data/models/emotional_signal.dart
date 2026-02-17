import 'package:love_court/core/enums/conversation_role.dart';

/// A single emotional signal detected by the PreParser.
///
/// DATA FLOW:
/// Raw conversation → PreParser LLM → `List<EmotionalSignal>`
///
/// Signals are the bridge between the LLM layer and the
/// deterministic ConflictEngine. The PreParser detects them,
/// the Engine maps them to Mongyi Law articles.
///
/// The PreParser must NOT assign meaning or blame —
/// it only describes what it observes.
class EmotionalSignal {
  const EmotionalSignal({
    required this.source,
    required this.signalType,
    required this.intensity,
    required this.description,
    this.detectedSarcasm = false,
    this.detectedDeflection = false,
  });

  /// Which party produced this signal.
  /// Used by the engine to build per-speaker article matches.
  final ConversationRole source;

  /// Category of the signal (e.g., "withdrawal", "escalation", "deflection").
  /// Must match keys in the engine's signal-to-article mapping table.
  final String signalType;

  /// Relative intensity used for heat scoring.
  ///
  /// PRD v1 weight scheme (applied by the engine, not the PreParser):
  /// - 0: no contribution to heat
  /// - 1: LOW emotion marker
  /// - 2: MEDIUM emotion marker or single escalation flag
  /// - 3+: HIGH emotion marker
  ///
  /// The engine applies its own weighting on top. A value of 0 is valid
  /// and means the signal was detected but carries no heat weight.
  final int intensity;

  /// Neutral description of what was detected.
  final String description;

  /// Whether sarcasm was detected in the source message.
  final bool detectedSarcasm;

  /// Whether emotional deflection was detected.
  final bool detectedDeflection;

  factory EmotionalSignal.fromJson(Map<String, dynamic> json) {
    return EmotionalSignal(
      source: ConversationRole.values.byName(json['source'] as String),
      signalType: json['signal_type'] as String,
      intensity: json['intensity'] as int,
      description: json['description'] as String,
      detectedSarcasm: json['detected_sarcasm'] as bool? ?? false,
      detectedDeflection: json['detected_deflection'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'source': source.name,
        'signal_type': signalType,
        'intensity': intensity,
        'description': description,
        'detected_sarcasm': detectedSarcasm,
        'detected_deflection': detectedDeflection,
      };
}
