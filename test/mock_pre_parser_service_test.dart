import 'package:flutter_test/flutter_test.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/mock/mock_pre_parser_service.dart';

void main() {
  group('MockPreParserService', () {
    late MockPreParserService service;

    setUp(() {
      // Arrange
      service = MockPreParserService();
    });

    List<String> signalTypes(PreParserResult result) {
      return result.signals.map((s) => s.signalType).toList();
    }

    test('"너 일부러 그런 거지?" -> assumption exactly once', () async {
      // Arrange
      final messages = <ConversationMessage>[
        ConversationMessage(
          role: ConversationRole.partyA,
          text: '너 일부러 그런 거지?',
          timestamp: DateTime(2026, 1, 1, 0, 0, 0),
        ),
      ];

      // Act
      final result = await service.analyzeConversation(messages);
      final types = signalTypes(result);

      // Assert
      expect(types.where((t) => t == 'assumption').length, 1);
    });

    test('"그래 네가 다 맞아 ^^" -> sarcasm exactly once', () async {
      // Arrange
      final messages = <ConversationMessage>[
        ConversationMessage(
          role: ConversationRole.partyA,
          text: '그래 네가 다 맞아 ^^',
          timestamp: DateTime(2026, 1, 1, 0, 0, 0),
        ),
      ];

      // Act
      final result = await service.analyzeConversation(messages);
      final types = signalTypes(result);

      // Assert
      expect(types.where((t) => t == 'sarcasm').length, 1);
    });

    test('"지난번에도 또 그랬잖아" -> contains past_reference', () async {
      // Arrange
      final messages = <ConversationMessage>[
        ConversationMessage(
          role: ConversationRole.partyA,
          text: '지난번에도 또 그랬잖아',
          timestamp: DateTime(2026, 1, 1, 0, 0, 0),
        ),
      ];

      // Act
      final result = await service.analyzeConversation(messages);
      final types = signalTypes(result);

      // Assert
      expect(types, contains('past_reference'));
    });

    test('"오늘 날씨 좋네" -> empty signals', () async {
      // Arrange
      final messages = <ConversationMessage>[
        ConversationMessage(
          role: ConversationRole.partyA,
          text: '오늘 날씨 좋네',
          timestamp: DateTime(2026, 1, 1, 0, 0, 0),
        ),
      ];

      // Act
      final result = await service.analyzeConversation(messages);
      final types = signalTypes(result);

      // Assert
      expect(types, isEmpty);
    });
  });
}
