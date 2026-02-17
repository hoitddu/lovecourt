import 'package:flutter_test/flutter_test.dart';

import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';

import 'package:love_court/data/models/emotional_signal.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/services/implementations/conflict_engine_impl.dart';

/// NOTE:
/// This test suite is designed to be "fixture-driven" and fully automatic.
/// It avoids manual UI input completely.
///
/// Assumptions (based on your refactor summary):
/// - PreParserResult has `signals: List<EmotionalSignal>`
/// - EmotionalSignal includes:
///    - speaker: ConversationRole
///    - signalType: String (e.g. "assumption", "past_reference", "escalation", "dismissal", "sarcasm", "deflection")
///    - intensity: int (0..5)
///    - detectedSarcasm: bool (optional)
///    - detectedDeflection: bool (optional)
///
/// - EngineResult includes:
///    - heatLevel: HeatLevel
///    - isRedMode: bool
///    - matchedArticlesGlobal: List<MongyiLaw>
///    - matchedArticlesBySpeaker: Map<ConversationRole, List<MongyiLaw>>
///
/// If any constructor/field names differ, adjust the small helper functions below.
/// The fixtures themselves should remain stable.

void main() {
  group('ConflictEngineImpl - Fixture Cases (20)', () {
    final engine = ConflictEngineImpl();

    test('Case 00 sanity: deterministic ordering on repeated runs', () {
      final parser = _pp([
        _sig(ConversationRole.partyA, 'assumption'),
        _sig(ConversationRole.partyA, 'past_reference'),
        _sig(ConversationRole.partyB, 'escalation'),
        _sig(ConversationRole.partyB, 'dismissal'),
      ]);

      final r1 = engine.evaluate(parser);
      final r2 = engine.evaluate(parser);
      final r3 = engine.evaluate(parser);

      expect(r1.heatLevel, equals(r2.heatLevel));
      expect(r2.heatLevel, equals(r3.heatLevel));

      expect(r1.isRedMode, equals(r2.isRedMode));
      expect(r2.isRedMode, equals(r3.isRedMode));

      // Global ordering must be identical every time
      final g1 = r1.matchedArticlesGlobal.map((m) => m.article).toList();
      final g2 = r2.matchedArticlesGlobal.map((m) => m.article).toList();
      final g3 = r3.matchedArticlesGlobal.map((m) => m.article).toList();
      expect(g1, equals(g2));
      expect(g2, equals(g3));

      // A/B ordering must be identical every time (map equality can be tricky; compare lists)
      expect(
        r1.matchedArticlesBySpeaker[ConversationRole.partyA],
        equals(r2.matchedArticlesBySpeaker[ConversationRole.partyA]),
      );
      expect(
        r2.matchedArticlesBySpeaker[ConversationRole.partyA],
        equals(r3.matchedArticlesBySpeaker[ConversationRole.partyA]),
      );
      expect(
        r1.matchedArticlesBySpeaker[ConversationRole.partyB],
        equals(r2.matchedArticlesBySpeaker[ConversationRole.partyB]),
      );
      expect(
        r2.matchedArticlesBySpeaker[ConversationRole.partyB],
        equals(r3.matchedArticlesBySpeaker[ConversationRole.partyB]),
      );
    });

    test('Case 01~20: heat + A/B article mapping', () {
      for (final c in _cases) {
        final parser = _pp(c.signals);
        final result = engine.evaluate(parser);

        // Heat level
        expect(
          result.heatLevel,
          c.expectedHeat,
          reason: 'Case ${c.id} "${c.name}" heat mismatch',
        );

        // Global articles must match (sorted deterministically)
        final globalArticles =
            result.matchedArticlesGlobal.map((m) => m.article).toList();
        expect(
          globalArticles,
          c.expectedGlobal,
          reason: 'Case ${c.id} "${c.name}" global articles mismatch',
        );

        // Per-speaker articles must match (sorted deterministically)
        expect(
          result.matchedArticlesBySpeaker[ConversationRole.partyA] ?? const <MongyiLaw>[],
          c.expectedA,
          reason: 'Case ${c.id} "${c.name}" Party A articles mismatch',
        );
        expect(
          result.matchedArticlesBySpeaker[ConversationRole.partyB] ?? const <MongyiLaw>[],
          c.expectedB,
          reason: 'Case ${c.id} "${c.name}" Party B articles mismatch',
        );

        // Red mode flag consistency
        expect(
          result.isRedMode,
          c.expectedHeat == HeatLevel.red,
          reason: 'Case ${c.id} "${c.name}" red flag mismatch',
        );
      }
    });

    test('Case 21: intensity=0 should not be forced to 1', () {
      // Should remain GREEN if only "neutral/low" signals with intensity 0 exist
      // (This validates your "no clamp(1,5)" refactor.)
      final parser = _pp([
        _sig(ConversationRole.partyA, 'neutral', intensity: 0),
        _sig(ConversationRole.partyB, 'neutral', intensity: 0),
      ]);

      final result = engine.evaluate(parser);
      expect(result.heatLevel, HeatLevel.green);
      expect(result.matchedArticlesGlobal, isEmpty);
    });
  });
}

/// ----------------------
/// Helpers (adjust if needed)
/// ----------------------

PreParserResult _pp(List<EmotionalSignal> signals) {
  return PreParserResult(
    signals: signals,
    conversationSummary: 'Test conversation.',
    dominantEmotions: const [],
  );
}

EmotionalSignal _sig(
  ConversationRole speaker,
  String type, {
  int intensity = 0,
  bool sarcasm = false,
  bool deflection = false,
}) {
  return EmotionalSignal(
    source: speaker,
    signalType: type,
    intensity: intensity,
    description: 'Test signal: $type from ${speaker.label}.',
    detectedSarcasm: sarcasm,
    detectedDeflection: deflection,
  );
}

/// Fixture case container
class _Case {
  _Case({
    required this.id,
    required this.name,
    required this.signals,
    required this.expectedHeat,
    required this.expectedGlobal,
    required this.expectedA,
    required this.expectedB,
  });

  final int id;
  final String name;
  final List<EmotionalSignal> signals;

  final HeatLevel expectedHeat;
  final List<MongyiLaw> expectedGlobal;
  final List<MongyiLaw> expectedA;
  final List<MongyiLaw> expectedB;
}

/// ----------------------
/// 20 Test Cases (editable later)
/// ----------------------
///
/// IMPORTANT:
/// These cases are "engine-level" fixtures. They bypass UI completely.
/// Adjust expectedHeat/expected articles if you tweak thresholds/weights later.
///
/// Signal type conventions used here (match your refactor summary):
/// - article1 triggers: withdrawal/silence/dismissal
/// - article2 triggers: assumption/mind_reading
/// - article3 triggers: past_reference/history_dredging
/// - article4 triggers: escalation/raised_voice
/// - article5 triggers: deflection/sarcasm/unspoken_expectation
///
/// Relationship Preservation (article6) is closing-only and should NOT appear
/// in engine matched lists (unless you purposely include it). We assume it is NOT included.

final List<_Case> _cases = [
  // GREEN (1~6): no triggerable signals
  _Case(
    id: 1,
    name: 'Simple misunderstanding',
    signals: [
      _sig(ConversationRole.partyA, 'neutral', intensity: 0),
      _sig(ConversationRole.partyB, 'neutral', intensity: 0),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),
  _Case(
    id: 2,
    name: 'Calm confirmation',
    signals: [
      _sig(ConversationRole.partyA, 'neutral', intensity: 1),
      _sig(ConversationRole.partyB, 'neutral', intensity: 1),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),
  _Case(
    id: 3,
    name: 'Light short reply (non-dismissal)',
    signals: [
      _sig(ConversationRole.partyB, 'neutral', intensity: 1),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),
  _Case(
    id: 4,
    name: 'Joke tone without sarcasm flag',
    signals: [
      _sig(ConversationRole.partyA, 'neutral', intensity: 1),
      _sig(ConversationRole.partyB, 'neutral', intensity: 1),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),
  _Case(
    id: 5,
    name: 'Fatigue mention only',
    signals: [
      _sig(ConversationRole.partyA, 'neutral', intensity: 1),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),
  _Case(
    id: 6,
    name: 'Opinion difference only',
    signals: [
      _sig(ConversationRole.partyA, 'neutral', intensity: 1),
      _sig(ConversationRole.partyB, 'neutral', intensity: 1),
    ],
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [],
    expectedA: const [],
    expectedB: const [],
  ),

  // GREEN (7~11): single signal — score stays below YELLOW threshold (3)
  //
  // Heat scoring (intensity=0 default for all _sig calls):
  // - assumption/mind_reading/past_reference: override +2 → score 2 → GREEN
  // - sarcasm/dismissal: no override, intensity 0 → +0 → GREEN
  _Case(
    id: 7,
    name: 'Soft assumption',
    signals: [
      _sig(ConversationRole.partyA, 'assumption'),
    ],
    // assumption override +2 → score=2 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article2],
    expectedA: const [MongyiLaw.article2],
    expectedB: const [],
  ),
  _Case(
    id: 8,
    name: 'Past recall',
    signals: [
      _sig(ConversationRole.partyA, 'past_reference'),
    ],
    // past_reference override +2 → score=2 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article3],
    expectedA: const [MongyiLaw.article3],
    expectedB: const [],
  ),
  _Case(
    id: 9,
    name: 'Sarcasm (^^)',
    signals: [
      _sig(ConversationRole.partyA, 'sarcasm', sarcasm: true),
    ],
    // sarcasm: no override, intensity=0 → +0 → score=0 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article5],
    expectedA: const [MongyiLaw.article5],
    expectedB: const [],
  ),
  _Case(
    id: 10,
    name: 'Dismissal / shutdown',
    signals: [
      _sig(ConversationRole.partyB, 'dismissal'),
    ],
    // dismissal: no override, intensity=0 → +0 → score=0 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article1],
    expectedA: const [],
    expectedB: const [MongyiLaw.article1],
  ),
  _Case(
    id: 11,
    name: 'Mind-reading expectation',
    signals: [
      _sig(ConversationRole.partyA, 'mind_reading'),
    ],
    // mind_reading override +2 → score=2 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article2],
    expectedA: const [MongyiLaw.article2],
    expectedB: const [],
  ),

  // YELLOW (12, 15): two high-weight signals push score to 3–5
  _Case(
    id: 12,
    name: 'Assumption + past (A/B split)',
    signals: [
      _sig(ConversationRole.partyA, 'past_reference'),
      _sig(ConversationRole.partyB, 'assumption'),
    ],
    // +2 + +2 = 4 → YELLOW
    expectedHeat: HeatLevel.yellow,
    expectedGlobal: const [MongyiLaw.article2, MongyiLaw.article3],
    expectedA: const [MongyiLaw.article3],
    expectedB: const [MongyiLaw.article2],
  ),
  _Case(
    id: 13,
    name: 'Escalation tone',
    signals: [
      _sig(ConversationRole.partyA, 'escalation'),
      _sig(ConversationRole.partyA, 'raised_voice'),
    ],
    // +1 + +1 = 2 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article4],
    expectedA: const [MongyiLaw.article4],
    expectedB: const [],
  ),
  _Case(
    id: 14,
    name: 'Sarcasm + dismissal',
    signals: [
      _sig(ConversationRole.partyA, 'sarcasm', sarcasm: true),
      _sig(ConversationRole.partyB, 'dismissal'),
    ],
    // +0 + +0 = 0 → GREEN (flags only affect article matching, not heat)
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article1, MongyiLaw.article5],
    expectedA: const [MongyiLaw.article5],
    expectedB: const [MongyiLaw.article1],
  ),
  _Case(
    id: 15,
    name: 'History dredging (strong past)',
    signals: [
      _sig(ConversationRole.partyA, 'history_dredging'),
      _sig(ConversationRole.partyA, 'past_reference'),
    ],
    // +2 + +2 = 4 → YELLOW
    expectedHeat: HeatLevel.yellow,
    expectedGlobal: const [MongyiLaw.article3],
    expectedA: const [MongyiLaw.article3],
    expectedB: const [],
  ),
  _Case(
    id: 16,
    name: 'Escalation + deflection',
    signals: [
      _sig(ConversationRole.partyA, 'escalation'),
      _sig(ConversationRole.partyB, 'deflection', deflection: true),
    ],
    // +1 + +0 = 1 → GREEN
    expectedHeat: HeatLevel.green,
    expectedGlobal: const [MongyiLaw.article4, MongyiLaw.article5],
    expectedA: const [MongyiLaw.article4],
    expectedB: const [MongyiLaw.article5],
  ),

  // ORANGE (17~19): multiple high-weight signals push score to 6–8
  _Case(
    id: 17,
    name: 'Assumption + past + escalation + dismissal',
    signals: [
      _sig(ConversationRole.partyA, 'assumption'),
      _sig(ConversationRole.partyA, 'past_reference'),
      _sig(ConversationRole.partyA, 'escalation'),
      _sig(ConversationRole.partyB, 'dismissal'),
      _sig(ConversationRole.partyA, 'raised_voice'),
    ],
    // +2 +2 +1 +0 +1 = 6 → ORANGE
    expectedHeat: HeatLevel.orange,
    expectedGlobal: const [
      MongyiLaw.article1,
      MongyiLaw.article2,
      MongyiLaw.article3,
      MongyiLaw.article4,
    ],
    expectedA: const [MongyiLaw.article2, MongyiLaw.article3, MongyiLaw.article4],
    expectedB: const [MongyiLaw.article1],
  ),
  _Case(
    id: 18,
    name: 'Mutual assumptions (both)',
    signals: [
      _sig(ConversationRole.partyA, 'assumption'),
      _sig(ConversationRole.partyB, 'assumption'),
      _sig(ConversationRole.partyA, 'escalation'),
      _sig(ConversationRole.partyB, 'escalation'),
      _sig(ConversationRole.partyA, 'past_reference'),
    ],
    // +2 +2 +1 +1 +2 = 8 → ORANGE
    expectedHeat: HeatLevel.orange,
    expectedGlobal: const [MongyiLaw.article2, MongyiLaw.article3, MongyiLaw.article4],
    expectedA: const [MongyiLaw.article2, MongyiLaw.article3, MongyiLaw.article4],
    expectedB: const [MongyiLaw.article2, MongyiLaw.article4],
  ),
  _Case(
    id: 19,
    name: 'High heat: assumption + multiple escalation + deflection',
    signals: [
      _sig(ConversationRole.partyA, 'assumption'),
      _sig(ConversationRole.partyA, 'escalation'),
      _sig(ConversationRole.partyA, 'raised_voice'),
      _sig(ConversationRole.partyB, 'deflection', deflection: true),
      _sig(ConversationRole.partyB, 'dismissal'),
      _sig(ConversationRole.partyA, 'past_reference'),
    ],
    // +2 +1 +1 +0 +0 +2 = 6 → ORANGE
    expectedHeat: HeatLevel.orange,
    expectedGlobal: const [
      MongyiLaw.article1,
      MongyiLaw.article2,
      MongyiLaw.article3,
      MongyiLaw.article4,
      MongyiLaw.article5,
    ],
    expectedA: const [MongyiLaw.article2, MongyiLaw.article3, MongyiLaw.article4],
    expectedB: const [MongyiLaw.article1, MongyiLaw.article5],
  ),
  _Case(
    id: 20,
    name: 'Sarcasm + escalation + past (mixed)',
    signals: [
      _sig(ConversationRole.partyA, 'sarcasm', sarcasm: true),
      _sig(ConversationRole.partyB, 'escalation'),
      _sig(ConversationRole.partyB, 'raised_voice'),
      _sig(ConversationRole.partyB, 'past_reference'),
      _sig(ConversationRole.partyA, 'deflection', deflection: true),
      _sig(ConversationRole.partyA, 'dismissal'),
    ],
    // +0 +1 +1 +2 +0 +0 = 4 → YELLOW
    expectedHeat: HeatLevel.yellow,
    expectedGlobal: const [
      MongyiLaw.article1,
      MongyiLaw.article3,
      MongyiLaw.article4,
      MongyiLaw.article5,
    ],
    expectedA: const [MongyiLaw.article1, MongyiLaw.article5],
    expectedB: const [MongyiLaw.article3, MongyiLaw.article4],
  ),
];
