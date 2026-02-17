/// Represents the emotional intensity of a conflict conversation.
///
/// Heat levels are determined by the [ConflictEngineService] based on
/// matched Mongyi Law articles and signal severity. The numeric score
/// is intentionally hidden — only the categorical level is exposed
/// to prevent gamification or blame-oriented interpretations.
///
/// Flow: PreParser signals → ConflictEngine → HeatLevel assignment
enum HeatLevel {
  /// Calm discussion, minor disagreements.
  /// No intervention needed beyond acknowledgment.
  green(
    label: 'Peaceful',
    courtMessage: 'The court recognizes a calm discussion.',
  ),

  /// Noticeable tension detected.
  /// Mediation suggestions are offered proactively.
  yellow(
    label: 'Warming Up',
    courtMessage: 'The court senses rising emotions.',
  ),

  /// Significant emotional escalation.
  /// Strong mediation language is applied.
  orange(
    label: 'Heated',
    courtMessage: 'The court urges both parties to take a breath.',
  ),

  /// Critical emotional state detected.
  /// Triggers RED mode: de-escalation is the sole priority.
  /// All output must focus exclusively on calming and safety.
  red(
    label: 'Critical',
    courtMessage: 'The court calls for an immediate recess.',
  );

  const HeatLevel({required this.label, required this.courtMessage});

  final String label;
  final String courtMessage;

  /// Whether this heat level triggers RED mode safety protocol.
  bool get isRedMode => this == HeatLevel.red;
}
