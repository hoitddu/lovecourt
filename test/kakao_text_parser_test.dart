import 'package:flutter_test/flutter_test.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/domain/parsers/kakao_text_parser.dart';

void main() {
  group('KakaoTextParser', () {
    const parser = KakaoTextParser();

    test('Format A with two names maps first->A and second->B', () {
      final raw = '''
홍길동 [오후 9:13] 안녕
김철수 [오후 9:14] 응
''';

      final messages = parser.parse(raw);

      expect(messages.length, 2);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[1].role, ConversationRole.partyB);
      expect(messages[0].text, '안녕');
      expect(messages[1].text, '응');
      expect(messages[0].timestamp, DateTime(2025, 1, 1, 21, 13, 0));
      expect(messages[1].timestamp, DateTime(2025, 1, 1, 21, 14, 0));
    });

    test('Header format supports multiline message block', () {
      final raw = '''
홍길동 [오후 9:13] 첫줄
둘째줄
셋째줄
김철수 [오후 9:14] 확인
''';

      final messages = parser.parse(raw);

      expect(messages.length, 2);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[0].text, '첫줄\n둘째줄\n셋째줄');
      expect(messages[1].role, ConversationRole.partyB);
      expect(messages[1].text, '확인');
    });

    test('No-name fallback alternates Party A/B', () {
      final raw = '''
안녕
응
뭐해
''';

      final messages = parser.parse(raw);

      expect(messages.length, 3);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[1].role, ConversationRole.partyB);
      expect(messages[2].role, ConversationRole.partyA);
      expect(messages[0].timestamp, DateTime(2025, 1, 1, 0, 0, 0));
      expect(messages[1].timestamp, DateTime(2025, 1, 1, 0, 1, 0));
      expect(messages[2].timestamp, DateTime(2025, 1, 1, 0, 2, 0));
    });

    test('Speaker prefixes A/B are used for role and removed from text', () {
      final raw = '''
A: "우리 이번 달 데이트 비용 벌써 다 쓴 거 알아?"
B: "아니, 그게 왜 내 탓이야?"
Party A: 통장이라도 만들자.
Party B: 적당히 좀 해.
''';

      final messages = parser.parse(raw);

      expect(messages.length, 4);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[1].role, ConversationRole.partyB);
      expect(messages[2].role, ConversationRole.partyA);
      expect(messages[3].role, ConversationRole.partyB);
      expect(messages[0].text, '"우리 이번 달 데이트 비용 벌써 다 쓴 거 알아?"');
      expect(messages[1].text, '"아니, 그게 왜 내 탓이야?"');
      expect(messages[2].text, '통장이라도 만들자.');
      expect(messages[3].text, '적당히 좀 해.');
    });

    test('Speaker prefix variants are parsed consistently', () {
      final raw = '''
a : 소문자 a + 공백 콜론
B： 전각 콜론
party b : party 소문자 + 공백
PARTY A: party 대문자
''';

      final messages = parser.parse(raw);

      expect(messages.length, 4);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[1].role, ConversationRole.partyB);
      expect(messages[2].role, ConversationRole.partyB);
      expect(messages[3].role, ConversationRole.partyA);
      expect(messages[0].text, '소문자 a + 공백 콜론');
      expect(messages[1].text, '전각 콜론');
      expect(messages[2].text, 'party 소문자 + 공백');
      expect(messages[3].text, 'party 대문자');
    });

    test('Empty speaker-prefix lines are ignored', () {
      final raw = '''
A:
B:   
A: 실제 메시지
''';

      final messages = parser.parse(raw);

      expect(messages.length, 1);
      expect(messages[0].role, ConversationRole.partyA);
      expect(messages[0].text, '실제 메시지');
    });
  });
}
