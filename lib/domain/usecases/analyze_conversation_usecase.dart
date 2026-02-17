import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/court_verdict.dart';
import 'package:love_court/data/services/interfaces/conflict_engine_service.dart';
import 'package:love_court/data/services/interfaces/judge_service.dart';
import 'package:love_court/data/services/interfaces/pre_parser_service.dart';

/// Orchestrates the full 3-layer AI pipeline.
///
/// DATA FLOW:
/// ```
/// ┌─────────────────────┐
/// │  Raw Conversation    │
/// └────────┬────────────┘
///          ▼
/// ┌─────────────────────┐
/// │  Layer 1: PreParser  │  (LLM — tone, sarcasm, emoji)
/// │  → EmotionalSignals  │
/// └────────┬────────────┘
///          ▼
/// ┌─────────────────────┐
/// │  Layer 2: Engine     │  (Rules — articles, heat level, redMode)
/// │  → EngineResult      │
/// └────────┬────────────┘
///          ▼
/// ┌─────────────────────┐
/// │  UseCase extracts    │  redMode = engineResult.isRedMode
/// │  redMode flag        │  (system-level enforcement)
/// └────────┬────────────┘
///          ▼
/// ┌─────────────────────┐
/// │  Layer 3: Judge      │  (LLM — narrative, mediation)
/// │  receives redMode    │  (does NOT infer it independently)
/// │  → CourtVerdict      │
/// └─────────────────────┘
/// ```
///
/// Each layer is isolated and injected via interfaces.
/// The use case is the ONLY place where all three connect.
/// RED mode is enforced here at system level — the Judge does not decide it.
class AnalyzeConversationUseCase {
  const AnalyzeConversationUseCase({
    required PreParserService preParser,
    required ConflictEngineService conflictEngine,
    required JudgeService judge,
  })  : _preParser = preParser,
        _conflictEngine = conflictEngine,
        _judge = judge;

  final PreParserService _preParser;
  final ConflictEngineService _conflictEngine;
  final JudgeService _judge;

  /// Runs the full pipeline and returns a [CourtVerdict].
  ///
  /// Steps:
  /// 1. PreParser analyzes raw messages → emotional signals
  /// 2. ConflictEngine maps signals → articles + heat level + redMode
  /// 3. UseCase extracts redMode flag from engine result
  /// 4. Judge generates narrative verdict, receiving redMode explicitly
  Future<CourtVerdict> execute(List<ConversationMessage> messages) async {
    // Layer 1: LLM Pre-Parser
    final parserResult = await _preParser.analyzeConversation(messages);

    // Layer 2: Rule-Based Engine (synchronous — no LLM)
    final engineResult = _conflictEngine.evaluate(parserResult);

    // System-level RED mode enforcement.
    // Extracted here so the Judge cannot override or ignore it.
    final redMode = engineResult.isRedMode;

    // Layer 3: LLM Judge — receives redMode as authoritative flag
    final verdict = await _judge.generateVerdict(
      engineResult: engineResult,
      parserResult: parserResult,
      redMode: redMode,
    );

    return verdict;
  }
}
