import 'package:flutter_test/flutter_test.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';
import 'package:love_court/data/models/emotional_signal.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/implementations/conflict_engine_impl.dart';

void main() {
  late ConflictEngineImpl engine;

  setUp(() {
    engine = ConflictEngineImpl();
  });

  PreParserResult makeResult(List<EmotionalSignal> signals) {
    return PreParserResult(
      signals: signals,
      conversationSummary: 'Test conversation.',
      dominantEmotions: const [],
    );
  }

  group('ConflictEngineImpl', () {
    // ─────────────────────────────────────────────
    // Test 1: GREEN — calm conversation
    // ─────────────────────────────────────────────
    test('GREEN: calm conversation with low-intensity neutral signal', () {
      final result = engine.evaluate(makeResult([
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'neutral',
          intensity: 0,
          description: 'Calm message.',
        ),
      ]));

      expect(result.heatLevel, HeatLevel.green);
      expect(result.isRedMode, false);
      // 'neutral' is not in the signal-to-article mapping.
      expect(result.matchedArticlesGlobal, isEmpty);
      expect(result.matchedArticlesBySpeaker[ConversationRole.partyA], isEmpty);
      expect(result.matchedArticlesBySpeaker[ConversationRole.partyB], isEmpty);
    });

    // ─────────────────────────────────────────────
    // Test 2: ORANGE — multiple weighted signals
    // ─────────────────────────────────────────────
    test('ORANGE: assumption + past_reference + escalation triggers articles 2,3,4', () {
      final result = engine.evaluate(makeResult([
        // assumption → +2 weight, article 2
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'assumption',
          intensity: 2,
          description: 'Party A assumed feelings.',
        ),
        // past_reference → +2 weight, article 3
        const EmotionalSignal(
          source: ConversationRole.partyB,
          signalType: 'past_reference',
          intensity: 2,
          description: 'Party B brought up the past.',
        ),
        // escalation → +1 weight, article 4
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'escalation',
          intensity: 3,
          description: 'Party A escalated.',
        ),
        // withdrawal → +1 (intensity=1, MED), article 1
        const EmotionalSignal(
          source: ConversationRole.partyB,
          signalType: 'withdrawal',
          intensity: 1,
          description: 'Party B withdrew.',
        ),
      ]));

      // Total: 2 + 2 + 1 + 1 = 6 → ORANGE (threshold: 6–8)
      expect(result.heatLevel, HeatLevel.orange);
      expect(result.isRedMode, false);

      // Matched articles should be sorted by enum order: 1, 2, 3, 4
      final articleEnums = result.matchedArticlesGlobal.map((m) => m.article).toList();
      expect(articleEnums, [
        MongyiLaw.article1,
        MongyiLaw.article2,
        MongyiLaw.article3,
        MongyiLaw.article4,
      ]);

      // Per-speaker: A triggered articles 2, 4; B triggered articles 1, 3
      expect(
        result.matchedArticlesBySpeaker[ConversationRole.partyA],
        [MongyiLaw.article2, MongyiLaw.article4],
      );
      expect(
        result.matchedArticlesBySpeaker[ConversationRole.partyB],
        [MongyiLaw.article1, MongyiLaw.article3],
      );
    });

    // ─────────────────────────────────────────────
    // Test 3: RED — high accumulation triggers red mode
    // ─────────────────────────────────────────────
    test('RED: many high-weight signals push score to 9+', () {
      final result = engine.evaluate(makeResult([
        // assumption × 2 = +4
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'assumption',
          intensity: 3,
          description: 'Assumption 1.',
        ),
        const EmotionalSignal(
          source: ConversationRole.partyB,
          signalType: 'assumption',
          intensity: 3,
          description: 'Assumption 2.',
        ),
        // past_reference × 2 = +4
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'past_reference',
          intensity: 4,
          description: 'Past ref 1.',
        ),
        const EmotionalSignal(
          source: ConversationRole.partyB,
          signalType: 'history_dredging',
          intensity: 3,
          description: 'History dredge.',
        ),
        // escalation = +1
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'escalation',
          intensity: 4,
          description: 'Escalation.',
        ),
      ]));

      // Total: 2+2+2+2+1 = 9 → RED (threshold: 9+)
      expect(result.heatLevel, HeatLevel.red);
      expect(result.isRedMode, true);

      // structuredNotes should contain RED_MODE: true
      expect(result.structuredNotes, contains('RED_MODE: true'));
    });

    // ─────────────────────────────────────────────
    // Test 4: Deterministic ordering
    // ─────────────────────────────────────────────
    test('deterministic: same input always produces same output order', () {
      final signals = [
        const EmotionalSignal(
          source: ConversationRole.partyB,
          signalType: 'escalation',
          intensity: 2,
          description: 'Escalation.',
        ),
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'assumption',
          intensity: 2,
          description: 'Assumption.',
        ),
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'withdrawal',
          intensity: 1,
          description: 'Withdrawal.',
        ),
      ];

      final result1 = engine.evaluate(makeResult(signals));
      final result2 = engine.evaluate(makeResult(signals));

      // Global articles should be identical order both times.
      final articles1 = result1.matchedArticlesGlobal.map((m) => m.article.id).toList();
      final articles2 = result2.matchedArticlesGlobal.map((m) => m.article.id).toList();
      expect(articles1, articles2);

      // Triggering signals within each article should be sorted identically.
      for (var i = 0; i < result1.matchedArticlesGlobal.length; i++) {
        expect(
          result1.matchedArticlesGlobal[i].triggeringSignals,
          result2.matchedArticlesGlobal[i].triggeringSignals,
        );
      }

      // Per-speaker maps should be identical.
      for (final role in ConversationRole.values) {
        expect(
          result1.matchedArticlesBySpeaker[role],
          result2.matchedArticlesBySpeaker[role],
        );
      }

      // Heat level should be identical.
      expect(result1.heatLevel, result2.heatLevel);

      // Structured notes should be identical.
      expect(result1.structuredNotes, result2.structuredNotes);
    });

    // ─────────────────────────────────────────────
    // Test 5: Intensity 0 contributes nothing
    // ─────────────────────────────────────────────
    test('intensity 0 signals contribute zero heat', () {
      final result = engine.evaluate(makeResult([
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'withdrawal',
          intensity: 0,
          description: 'Barely noticeable withdrawal.',
        ),
      ]));

      // withdrawal has no weight override, intensity 0 → +0 → GREEN
      expect(result.heatLevel, HeatLevel.green);
      // But article 1 still matches (article matching is independent of heat).
      expect(
        result.matchedArticlesGlobal.map((m) => m.article).toList(),
        [MongyiLaw.article1],
      );
    });

    // ─────────────────────────────────────────────
    // Test 6: Sarcasm and deflection flags trigger Article 5
    // ─────────────────────────────────────────────
    test('detectedSarcasm and detectedDeflection flags trigger Article 5', () {
      final result = engine.evaluate(makeResult([
        const EmotionalSignal(
          source: ConversationRole.partyA,
          signalType: 'neutral',
          intensity: 1,
          description: 'Neutral but sarcastic.',
          detectedSarcasm: true,
          detectedDeflection: true,
        ),
      ]));

      // 'neutral' not in map, but flags cause 'sarcasm' and 'deflection' matches.
      final articles = result.matchedArticlesGlobal.map((m) => m.article).toList();
      expect(articles, contains(MongyiLaw.article5));
    });
  });
}
