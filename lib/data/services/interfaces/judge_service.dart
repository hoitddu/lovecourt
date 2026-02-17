import 'package:love_court/data/models/court_verdict.dart';
import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/models/pre_parser_result.dart';

/// Layer 3: LLM Judge Service
///
/// Responsibility:
/// - Accepts [EngineResult] + [PreParserResult] for full context
/// - Receives explicit [redMode] flag from the UseCase
/// - Generates a narrative summary in courtroom theme
/// - Produces mediation suggestions
/// - Adds a closing judge comment
/// - Enforces tone policy (no blame, reconciliation-oriented)
///
/// Strict constraints:
/// - Must NEVER assign blame or fault
/// - Must NEVER use responsibility percentages
/// - Must ALWAYS end with reconciliation language
/// - When [redMode] is true, must focus EXCLUSIVELY on de-escalation
/// - Must validate output against [TonePolicy.prohibitedTerms]
/// - Must NOT infer red mode by itself — the flag is authoritative
///
/// Implementations:
/// - [MockJudgeService] for development
/// - Future: OpenAI/Claude API implementation
abstract interface class JudgeService {
  /// Generates the final court verdict from engine results.
  ///
  /// [engineResult] provides the matched articles and heat level.
  /// [parserResult] provides the raw emotional context for narrative generation.
  /// [redMode] is the system-level flag from the UseCase. When true, the
  /// Judge MUST switch to de-escalation-only output regardless of its own
  /// analysis. This ensures RED mode is enforced deterministically.
  ///
  /// Throws [JudgeError] if generation fails.
  /// Throws [TonePolicyViolation] if output violates tone rules.
  Future<CourtVerdict> generateVerdict({
    required EngineResult engineResult,
    required PreParserResult parserResult,
    required bool redMode,
  });
}
