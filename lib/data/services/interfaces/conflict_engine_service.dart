import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/models/pre_parser_result.dart';

/// Layer 2: Rule-Based Conflict Engine Service
///
/// Responsibility:
/// - Accepts [PreParserResult] (emotional signals)
/// - Maps signals to predefined [MongyiLaw] articles
/// - Calculates [HeatLevel] (GREEN/YELLOW/ORANGE/RED)
/// - Returns deterministic [EngineResult]
///
/// Strict constraints:
/// - Must be 100% deterministic — no LLM involvement
/// - Must NOT create new articles beyond the [MongyiLaw] enum
/// - Must NOT assign blame or responsibility percentages
/// - Heat level must not expose raw numeric scores
/// - Must flag RED mode when critical threshold is reached
///
/// This service has exactly ONE implementation since it is
/// purely rule-based and not environment-dependent.
abstract interface class ConflictEngineService {
  /// Processes pre-parsed signals through the rule engine.
  ///
  /// Returns an [EngineResult] containing matched articles
  /// and the computed heat level.
  ///
  /// Throws [ConflictEngineError] if signals are malformed.
  EngineResult evaluate(PreParserResult parserResult);
}
