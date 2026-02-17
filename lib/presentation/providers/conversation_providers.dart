import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/court_verdict.dart';
import 'package:love_court/presentation/providers/service_providers.dart';

/// Holds the current conversation messages entered by the user.
final conversationMessagesProvider =
    NotifierProvider<ConversationNotifier, List<ConversationMessage>>(
  ConversationNotifier.new,
);

class ConversationNotifier extends Notifier<List<ConversationMessage>> {
  @override
  List<ConversationMessage> build() => [];

  void addMessage(ConversationRole role, String text) {
    state = [
      ...state,
      ConversationMessage(
        role: role,
        text: text,
        timestamp: DateTime.now(),
      ),
    ];
  }

  void clear() => state = [];
}

/// Tracks which party is currently typing.
final activeRoleProvider =
    StateProvider<ConversationRole>((ref) => ConversationRole.partyA);

/// Runs the full 3-layer analysis pipeline.
/// This is an async provider that is manually triggered.
final verdictProvider =
    AsyncNotifierProvider<VerdictNotifier, CourtVerdict?>(
  VerdictNotifier.new,
);

class VerdictNotifier extends AsyncNotifier<CourtVerdict?> {
  @override
  Future<CourtVerdict?> build() async => null;

  /// Triggers analysis of the current conversation.
  Future<void> analyze() async {
    final messages = ref.read(conversationMessagesProvider);
    if (messages.isEmpty) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final useCase = ref.read(analyzeConversationUseCaseProvider);
      return useCase.execute(messages);
    });
  }

  /// Resets the verdict for a new session.
  void reset() => state = const AsyncData(null);
}
