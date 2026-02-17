import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/domain/usecases/analyze_conversation_usecase.dart';
import 'package:love_court/presentation/providers/service_providers.dart';
import 'package:love_court/presentation/screens/analyzing_screen.dart';
import 'package:love_court/presentation/screens/conversation_input_screen.dart';
import 'package:love_court/presentation/screens/verdict_screen.dart';
import 'package:love_court/presentation/widgets/character_avatar.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final useCase = ref.watch(analyzeConversationUseCaseProvider);

    Future<void> runScenario(List<ConversationMessage> messages) async {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AnalyzingScreen()));

      final verdict = await useCase.execute(messages);

      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                VerdictScreen(verdict: verdict, finalMessages: messages),
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 1. Logo / Seal
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.2),
                        width: 4,
                      ),
                    ),
                    child: Icon(
                      Icons.balance_rounded,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 2. Character & Speech Bubble
                  Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      const CharacterAvatar(
                        type: CharacterType.judge,
                        size: 140,
                      ),
                      Positioned(
                        right: -60,
                        top: -20,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            AppStringsKo.homeJudgeGreeting,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // 3. Titles
                  Text(
                    AppStringsKo.homeTitle,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontSize: 36,
                      shadows: [
                        Shadow(
                          color: theme.colorScheme.primary.withOpacity(0.2),
                          offset: const Offset(2, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppStringsKo.homeSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // 4. CTA
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ConversationInputScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text(AppStringsKo.homeStartButton),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 5. Disclaimer
                  Text(
                    AppStringsKo.homeDisclaimer,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                    ),
                  ),

                  // 6. Dev Panel (Hidden in Release)
                  if (kDebugMode) ...[
                    const SizedBox(height: 60),
                    const Divider(),
                    const SizedBox(height: 12),
                    Text(
                      'DEV TEST PANEL',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _DevButton(
                          label: 'GREEN',
                          color: Colors.green,
                          onTap: () => runScenario([
                            ConversationMessage(
                              role: ConversationRole.partyA,
                              text: "우리 맛있는 거 먹으러 갈까?",
                              timestamp: DateTime.now(),
                            ),
                            ConversationMessage(
                              role: ConversationRole.partyB,
                              text: "좋아! 뭐 먹고 싶어?",
                              timestamp: DateTime.now(),
                            ),
                          ]),
                        ),
                        _DevButton(
                          label: 'ORANGE',
                          color: Colors.orange,
                          onTap: () => runScenario([
                            ConversationMessage(
                              role: ConversationRole.partyA,
                              text: "너는 왜 항상 내 말을 무시해?",
                              timestamp: DateTime.now(),
                            ),
                            ConversationMessage(
                              role: ConversationRole.partyB,
                              text: "무시한 적 없어. 네가 예민한 거야.",
                              timestamp: DateTime.now(),
                            ),
                          ]),
                        ),
                        _DevButton(
                          label: 'RED',
                          color: Colors.red,
                          onTap: () => runScenario([
                            ConversationMessage(
                              role: ConversationRole.partyA,
                              text: "진짜 최악이다. 헤어지자.",
                              timestamp: DateTime.now(),
                            ),
                            ConversationMessage(
                              role: ConversationRole.partyB,
                              text: "그래 끝내. 꼴도 보기 싫어.",
                              timestamp: DateTime.now(),
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DevButton extends StatelessWidget {
  const _DevButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
