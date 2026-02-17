import 'package:love_court/core/enums/conversation_role.dart';

/// A single message in the couple's conversation.
///
/// This is raw input before any AI processing.
/// Messages flow into the PreParser as-is, preserving original
/// text including emoji, slang, and casing.
class ConversationMessage {
  const ConversationMessage({
    required this.role,
    required this.text,
    required this.timestamp,
  });

  final ConversationRole role;
  final String text;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'role': role.name,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ConversationMessage.fromJson(Map<String, dynamic> json) {
    return ConversationMessage(
      role: ConversationRole.values.byName(json['role'] as String),
      text: json['text'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
