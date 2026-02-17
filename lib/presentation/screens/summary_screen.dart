import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/theme/app_theme.dart';
import 'package:love_court/presentation/providers/conversation_providers.dart';

/// Screen 5: Full Summary Screen
///
/// Provides a comprehensive view of the entire session:
/// - Original conversation messages
/// - All matched articles with mediation hints
/// - The full judge commentary
/// - Option to start a new session
class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final messages = ref.watch(conversationMessagesProvider);
    final verdictAsync = ref.watch(verdictProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Session Summary')),
      body: verdictAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (verdict) {
          if (verdict == null) {
            return const Center(child: Text('No summary available.'));
          }

          final heatColor = AppTheme.heatLevelColor(verdict.heatLevel);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Session overview
              Card(
                color: heatColor.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Session Overview',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Heat Level: ${verdict.heatLevel.label}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: heatColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${messages.length} messages analyzed',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        '${verdict.matchedArticles.length} articles matched',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Conversation transcript
              Text(
                'Conversation Transcript',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...messages.map((msg) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${msg.role.label}: ${msg.text}',
                      style: theme.textTheme.bodySmall,
                    ),
                  )),
              const SizedBox(height: 16),

              // Article details
              if (verdict.matchedArticles.isNotEmpty) ...[
                Text(
                  'Matched Articles & Guidance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...verdict.matchedArticles.map((article) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${article.id}: ${article.title}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              article.description,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline,
                                    size: 16,
                                    color: theme
                                        .colorScheme.onSecondaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      article.mediationHint,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: theme
                                            .colorScheme.onSecondaryContainer,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 16),
              ],

              // Closing
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    verdict.judgeComment,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              OutlinedButton.icon(
                onPressed: () {
                  ref.read(conversationMessagesProvider.notifier).clear();
                  ref.read(verdictProvider.notifier).reset();
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: const Icon(Icons.restart_alt),
                label: const Text('Start New Session'),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}
