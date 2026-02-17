import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/pre_parser_result.dart';

/// Layer 1: LLM Pre-Parser Service
///
/// Responsibility:
/// - Accepts raw conversation messages
/// - Uses LLM to interpret tone, sarcasm, slang, emoji meaning
/// - Outputs structured [PreParserResult] with emotional signals
///
/// Strict constraints:
/// - Must NOT judge or assign responsibility
/// - Must NOT generate opinions about who is "right"
/// - Output must be structured JSON (converted to [PreParserResult])
/// - Must be culturally aware of informal language
///
/// Implementations:
/// - [MockPreParserService] for development
/// - Future: OpenAI/Claude API implementation
abstract interface class PreParserService {
  /// Analyzes a conversation and extracts emotional signals.
  ///
  /// Takes the full [messages] list to enable contextual analysis
  /// (e.g., detecting escalation patterns across multiple messages).
  ///
  /// Throws [PreParserError] if analysis fails.
  Future<PreParserResult> analyzeConversation(
    List<ConversationMessage> messages,
  );
}
