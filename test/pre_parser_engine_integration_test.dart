import 'package:flutter_test/flutter_test.dart';

import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';

import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/services/implementations/conflict_engine_impl.dart';
import 'package:love_court/data/services/mock/mock_pre_parser_service.dart';

/// Integration tests:
/// Conversation text -> MockPreParserService -> ConflictEngineImpl
///
/// Purpose:
/// - Validate that real-ish user text produces expected signals & article mapping.
/// - Avoid manual UI input, fully automated via flutter test.
///
/// Notes:
/// - These tests depend on your MockPreParser keyword rules.
/// - If you update mock parsing rules, update expected outcomes here.
/// - We only assert stable outcomes: heat level + triggered articles by speaker.

void main() {
  group('PreParser(Mock) -> Engine integration (text fixtures)', () {
    final preParser = MockPreParserService();
    final engine = ConflictEngineImpl();

    Future<_Result> run(List<ConversationMessage> messages) async {
      final parserResult = await preParser.analyzeConversation(messages);
      final engineResult = engine.evaluate(parserResult);

      final a = engineResult.matchedArticlesBySpeaker[ConversationRole.partyA] ?? const <MongyiLaw>[];
      final b = engineResult.matchedArticlesBySpeaker[ConversationRole.partyB] ?? const <MongyiLaw>[];
      final globalArticles = engineResult.matchedArticlesGlobal.map((m) => m.article).toList();

      return _Result(
        heat: engineResult.heatLevel,
        a: a,
        b: b,
        global: globalArticles,
      );
    }

    test('IT01 GREEN: calm misunderstanding', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '아까 좀 무뚝뚝했던 것 같아.', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '아니야 그냥 피곤했어.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.heat, HeatLevel.green);
      expect(r.global, isEmpty);
    });

    test('IT02 assumption -> Article2 (A)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '너 일부러 그런 거지?', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '아니야 진짜 몰랐어.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      // Depending on your thresholds this might still be GREEN.
      // The important part: Article2 should be triggered for A.
      expect(r.a, contains(MongyiLaw.article2));
      expect(r.b, isNot(contains(MongyiLaw.article2)));
      expect(r.global, contains(MongyiLaw.article2));
    });

    test('IT03 past_reference -> Article3 (A)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '지난번에도 그랬잖아.', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '그건 상황이 달랐어.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.a, contains(MongyiLaw.article3));
      expect(r.global, contains(MongyiLaw.article3));
    });

    test('IT04 sarcasm (^^) -> Article5 (A)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '그래 네가 다 맞아 ^^', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '그런 말 하지마.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.a, contains(MongyiLaw.article5));
      expect(r.global, contains(MongyiLaw.article5));
    });

    test('IT05 dismissal -> Article1 (B)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '왜 대답 안 해?', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '됐어.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.b, contains(MongyiLaw.article1));
      expect(r.global, contains(MongyiLaw.article1));
    });

    test('IT06 ORANGE-ish: assumption + past split (A=3, B=2)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '예전에도 그랬잖아.', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '너 원래 일부러 그러잖아.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.a, contains(MongyiLaw.article3));
      expect(r.b, contains(MongyiLaw.article2));
      expect(r.global, containsAll([MongyiLaw.article2, MongyiLaw.article3]));

      // Heat level can vary by your scoring thresholds; don't over-constrain.
      expect(r.heat, isNot(HeatLevel.green));
    });

    test('IT07 escalation -> Article4 (A)', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '왜 자꾸 이런 식이야!!!', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '목소리 좀 낮춰.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
      ]);

      expect(r.a, contains(MongyiLaw.article4));
      expect(r.global, contains(MongyiLaw.article4));
    });

    test('IT08 RED-ish: mixed strong signals should trigger redMode sometimes', () async {
      final r = await run([
        ConversationMessage(role: ConversationRole.partyA, text: '넌 절대 안 변해!!! 지난번에도 그랬잖아!!!', timestamp: DateTime(2025, 1, 1, 0, 0, 0)),
        ConversationMessage(role: ConversationRole.partyB, text: '그만 좀 해. 됐어.', timestamp: DateTime(2025, 1, 1, 0, 1, 0)),
        ConversationMessage(role: ConversationRole.partyA, text: '또 회피하지 마. 너 일부러 그러는 거잖아.', timestamp: DateTime(2025, 1, 1, 0, 2, 0)),
      ]);

      // Don't hardcode RED if your thresholds are tuned conservatively,
      // but assert that multiple core articles appear.
      expect(r.global, contains(MongyiLaw.article2)); // assumption
      expect(r.global, contains(MongyiLaw.article3)); // past
      expect(r.global, contains(MongyiLaw.article4)); // escalation
      expect(r.global, contains(MongyiLaw.article1)); // dismissal/withdrawal likely
    });
  });
}

class _Result {
  _Result({
    required this.heat,
    required this.a,
    required this.b,
    required this.global,
  });

  final HeatLevel heat;
  final List<MongyiLaw> a;
  final List<MongyiLaw> b;
  final List<MongyiLaw> global;
}
