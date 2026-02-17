import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';

/// Output of the deterministic ConflictEngine.
///
/// DATA FLOW:
/// PreParserResult → ConflictEngine → EngineResult
///                                     ↓
///                                 JudgeService (with explicit redMode flag)
///
/// This is a pure rule-based result. No LLM is involved.
/// The engine maps emotional signals to Mongyi Law articles
/// and computes a heat level.
///
/// Speaker-aware: articles are tracked both globally and per-speaker
/// to support "Observation Points per party" in the verdict UI.
class EngineResult {
  const EngineResult({
    required this.heatLevel,
    required this.isRedMode,
    required this.matchedArticlesGlobal,
    required this.matchedArticlesBySpeaker,
    required this.structuredNotes,
  });

  /// The determined heat level for this conversation.
  final HeatLevel heatLevel;

  /// System-level RED mode flag, derived from [heatLevel].
  /// When true, the UseCase passes this to JudgeService so tone policy
  /// is enforced deterministically — the Judge must NOT infer red mode itself.
  final bool isRedMode;

  /// All matched Mongyi Law articles across both speakers, sorted by
  /// article enum order for deterministic output.
  /// Article 6 (closing principle) is NOT included here — it is always
  /// appended by the Judge layer.
  final List<MatchedArticle> matchedArticlesGlobal;

  /// Matched articles per speaker for the "Observation Points" feature.
  /// Keys are [ConversationRole.partyA] and [ConversationRole.partyB].
  /// Each list is sorted by article enum order.
  final Map<ConversationRole, List<MongyiLaw>> matchedArticlesBySpeaker;

  /// A stable, structured summary for the Judge LLM prompt.
  /// Contains heat level, matched articles, and per-speaker observations
  /// in a deterministic format that produces consistent Judge output.
  final String structuredNotes;
}

/// An article matched by the engine, with the signal types that triggered it.
/// [triggeringSignals] is sorted alphabetically for deterministic output.
class MatchedArticle {
  const MatchedArticle({
    required this.article,
    required this.triggeringSignals,
  });

  final MongyiLaw article;

  /// The signal types from the PreParser that caused this match.
  /// Sorted alphabetically to ensure deterministic ordering.
  final List<String> triggeringSignals;
}
