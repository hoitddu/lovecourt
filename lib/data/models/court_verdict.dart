import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';

/// The final output presented to the user.
///
/// DATA FLOW (complete pipeline):
/// ```
/// ConversationMessage[] → PreParser → EmotionalSignals
///                                      ↓
///                                ConflictEngine → EngineResult
///                                                  ↓
///                              UseCase (redMode flag) → JudgeService
///                                                        ↓
///                                                    CourtVerdict → UI
/// ```
///
/// This is the culmination of all three layers.
/// It contains everything the UI needs to render the courtroom verdict.
class CourtVerdict {
  const CourtVerdict({
    required this.heatLevel,
    required this.isRedMode,
    required this.matchedArticles,
    required this.judgeSummary,
    required this.mediationSuggestions,
    required this.judgeComment,
    this.redModeMessage,
  });

  /// The emotional temperature of the conversation.
  final HeatLevel heatLevel;

  /// Whether RED mode was triggered. When true, [redModeMessage] is set
  /// and the UI should prioritize de-escalation display.
  final bool isRedMode;

  /// Articles from Mongyi Law that apply to this conflict (sorted by enum order).
  /// For MVP, this is the global list from EngineResult.matchedArticlesGlobal.
  final List<MongyiLaw> matchedArticles;

  /// The Judge's narrative summary of the conflict.
  /// Written in courtroom-themed, reconciliation-oriented language.
  final String judgeSummary;

  /// Actionable suggestions for both parties.
  /// Each suggestion is phrased as an invitation, never a command.
  final List<String> mediationSuggestions;

  /// A closing statement from the Judge.
  /// Must follow tone policy and end with reconciliation language.
  final String judgeComment;

  /// Special de-escalation message shown only in RED mode.
  /// Null when [isRedMode] is false.
  final String? redModeMessage;
}
