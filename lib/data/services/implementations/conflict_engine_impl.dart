import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';
import 'package:love_court/data/models/emotional_signal.dart';
import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/interfaces/conflict_engine_service.dart';

/// Production implementation of the rule-based Conflict Engine.
///
/// This is the ONLY layer that is purely deterministic.
/// No LLM calls. No network requests. No randomness.
///
/// MVP v1 signal-to-article mapping:
/// - Maps PreParser signal types to the 5 triggerable Mongyi Law articles
/// - Article 6 (Relationship Preservation) is never triggered — always appended
/// - Heat scoring uses explainable weights per PRD v1
/// - Output is fully sorted for deterministic snapshots
class ConflictEngineImpl implements ConflictEngineService {
  // ─────────────────────────────────────────────────────────
  // Signal-to-Article mapping (MVP v1)
  // ─────────────────────────────────────────────────────────

  /// Maps signal types to the Mongyi Law articles they can trigger.
  /// Only articles 1–5 appear here. Article 6 is always appended by the Judge.
  static const Map<String, List<MongyiLaw>> _signalToArticles = {
    // Article 1: Response Consideration
    'withdrawal': [MongyiLaw.article1],
    'silence': [MongyiLaw.article1],
    'short_response': [MongyiLaw.article1],
    'dismissal': [MongyiLaw.article1],

    // Article 2: Emotional Confirmation Duty (assumptions)
    'assumption': [MongyiLaw.article2],
    'mind_reading': [MongyiLaw.article2],
    'emotional_assumption': [MongyiLaw.article2],

    // Article 3: Past Closure
    'past_reference': [MongyiLaw.article3],
    'history_dredging': [MongyiLaw.article3],

    // Article 4: Expression Temperature Control (escalation)
    'escalation': [MongyiLaw.article4],
    'raised_voice': [MongyiLaw.article4],
    'aggressive_tone': [MongyiLaw.article4],

    // Article 5: Mind-Reading Prohibition (deflection / unspoken expectations)
    'deflection': [MongyiLaw.article5],
    'unspoken_expectation': [MongyiLaw.article5],
    'sarcasm': [MongyiLaw.article5],
  };

  // ─────────────────────────────────────────────────────────
  // Heat scoring weights (PRD v1)
  // ─────────────────────────────────────────────────────────

  /// Per-signal weight overrides by signal type.
  /// Signals not listed here use the default weight derived from intensity.
  ///
  /// PRD v1 scheme:
  /// - assumption / mind_reading: +2 (high weight — easily escalates)
  /// - past_reference / history_dredging: +2
  /// - escalation / raised_voice / aggressive_tone: +1 each
  /// - other signals: mapped from intensity (HIGH=+2, MED=+1, LOW=+0)
  static const Map<String, int> _signalWeightOverrides = {
    'assumption': 2,
    'mind_reading': 2,
    'emotional_assumption': 2,
    'past_reference': 2,
    'history_dredging': 2,
    'escalation': 1,
    'raised_voice': 1,
    'aggressive_tone': 1,
  };

  /// Heat level thresholds. Internal only — never exposed to UI.
  /// GREEN:  0–2
  /// YELLOW: 3–5
  /// ORANGE: 6–8
  /// RED:    9+
  static const int _yellowThreshold = 3;
  static const int _orangeThreshold = 6;
  static const int _redThreshold = 9;

  // ─────────────────────────────────────────────────────────
  // Main evaluation
  // ─────────────────────────────────────────────────────────

  @override
  EngineResult evaluate(PreParserResult parserResult) {
    final signals = parserResult.signals;

    // Step 1: Match signals to Mongyi Law articles (global + per-speaker).
    final globalMatches = <MongyiLaw, Set<String>>{};
    final speakerMatches = <ConversationRole, Set<MongyiLaw>>{
      ConversationRole.partyA: {},
      ConversationRole.partyB: {},
    };

    for (final signal in signals) {
      _matchSignal(signal.signalType, signal.source, globalMatches, speakerMatches);

      // Sarcasm flag → Article 5 (Mind-Reading Prohibition / deflection).
      if (signal.detectedSarcasm) {
        _matchSignal('sarcasm', signal.source, globalMatches, speakerMatches);
      }

      // Deflection flag → Article 5.
      if (signal.detectedDeflection) {
        _matchSignal('deflection', signal.source, globalMatches, speakerMatches);
      }
    }

    // Step 2: Build sorted global matched articles list.
    final sortedGlobalArticles = globalMatches.entries.toList()
      ..sort((a, b) => a.key.index.compareTo(b.key.index));

    final matchedArticlesGlobal = sortedGlobalArticles
        .map((entry) => MatchedArticle(
              article: entry.key,
              triggeringSignals: entry.value.toList()..sort(),
            ))
        .toList();

    // Step 3: Build sorted per-speaker maps.
    final matchedArticlesBySpeaker = <ConversationRole, List<MongyiLaw>>{};
    for (final role in ConversationRole.values) {
      final articles = speakerMatches[role]!.toList()
        ..sort((a, b) => a.index.compareTo(b.index));
      matchedArticlesBySpeaker[role] = articles;
    }

    // Step 4: Compute heat score using explainable weights.
    final heatScore = _computeHeatScore(signals);
    final heatLevel = _determineHeatLevel(heatScore);

    // Step 5: Build structured notes for the Judge prompt.
    final structuredNotes = _buildStructuredNotes(
      heatLevel: heatLevel,
      matchedArticlesGlobal: matchedArticlesGlobal,
      matchedArticlesBySpeaker: matchedArticlesBySpeaker,
      parserResult: parserResult,
    );

    return EngineResult(
      heatLevel: heatLevel,
      isRedMode: heatLevel.isRedMode,
      matchedArticlesGlobal: matchedArticlesGlobal,
      matchedArticlesBySpeaker: matchedArticlesBySpeaker,
      structuredNotes: structuredNotes,
    );
  }

  // ─────────────────────────────────────────────────────────
  // Private helpers
  // ─────────────────────────────────────────────────────────

  /// Matches a single signal type to articles and records it in both
  /// global and per-speaker collections.
  void _matchSignal(
    String signalType,
    ConversationRole speaker,
    Map<MongyiLaw, Set<String>> globalMatches,
    Map<ConversationRole, Set<MongyiLaw>> speakerMatches,
  ) {
    final articles = _signalToArticles[signalType];
    if (articles == null) return;

    for (final article in articles) {
      globalMatches.putIfAbsent(article, () => {}).add(signalType);
      speakerMatches[speaker]!.add(article);
    }
  }

  /// Computes heat score using PRD v1 weighted scheme.
  ///
  /// For each signal:
  /// 1. If the signal type has a weight override, use that.
  /// 2. Otherwise, derive weight from intensity:
  ///    - intensity >= 3 → HIGH → +2
  ///    - intensity >= 1 → MEDIUM → +1
  ///    - intensity == 0 → LOW → +0
  ///
  /// The raw intensity of 0 is preserved (no forced minimum).
  int _computeHeatScore(List<EmotionalSignal> signals) {
    var score = 0;
    for (final signal in signals) {
      final override = _signalWeightOverrides[signal.signalType];
      if (override != null) {
        score += override;
      } else {
        // Derive from intensity: HIGH(3+)=+2, MED(1-2)=+1, LOW(0)=+0
        if (signal.intensity >= 3) {
          score += 2;
        } else if (signal.intensity >= 1) {
          score += 1;
        }
        // intensity 0 contributes nothing
      }
    }
    return score;
  }

  /// Maps heat score to a [HeatLevel].
  /// The numeric score is consumed here and never leaves this method.
  HeatLevel _determineHeatLevel(int heatScore) {
    if (heatScore >= _redThreshold) return HeatLevel.red;
    if (heatScore >= _orangeThreshold) return HeatLevel.orange;
    if (heatScore >= _yellowThreshold) return HeatLevel.yellow;
    return HeatLevel.green;
  }

  /// Builds a stable, structured string for the Judge LLM prompt.
  /// Deterministic format ensures identical engine output → identical Judge input.
  String _buildStructuredNotes({
    required HeatLevel heatLevel,
    required List<MatchedArticle> matchedArticlesGlobal,
    required Map<ConversationRole, List<MongyiLaw>> matchedArticlesBySpeaker,
    required PreParserResult parserResult,
  }) {
    final buf = StringBuffer();

    buf.writeln('HEAT_LEVEL: ${heatLevel.name}');
    buf.writeln('RED_MODE: ${heatLevel.isRedMode}');
    buf.writeln('');

    buf.writeln('MATCHED_ARTICLES:');
    if (matchedArticlesGlobal.isEmpty) {
      buf.writeln('  (none)');
    } else {
      for (final m in matchedArticlesGlobal) {
        buf.writeln('  - ${m.article.id} ${m.article.title}');
        buf.writeln('    triggers: ${m.triggeringSignals.join(', ')}');
      }
    }
    buf.writeln('');

    buf.writeln('PER_SPEAKER:');
    for (final role in ConversationRole.values) {
      final articles = matchedArticlesBySpeaker[role] ?? [];
      final ids = articles.map((a) => a.id).join(', ');
      buf.writeln('  ${role.label}: ${ids.isEmpty ? '(none)' : ids}');
    }
    buf.writeln('');

    buf.writeln('DOMINANT_EMOTIONS: ${parserResult.dominantEmotions.join(', ')}');
    buf.writeln('SUMMARY: ${parserResult.conversationSummary}');

    return buf.toString();
  }
}
