import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/theme/app_theme.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/court_verdict.dart';
import 'package:love_court/presentation/providers/conversation_providers.dart';
import 'package:love_court/presentation/utils/share_card_downloader.dart';
import 'package:love_court/presentation/utils/share_card_share.dart';
import 'package:love_court/presentation/widgets/character_avatar.dart';
import 'package:love_court/presentation/widgets/share_card.dart';

/// Screen 4: Verdict Screen
///
/// Displays the CourtVerdict in a "Viral Share Card" style layout.
/// Features a single unified card containing the verdict details,
/// topped with the Judge character.
class VerdictScreen extends ConsumerStatefulWidget {
  const VerdictScreen({super.key, this.verdict, this.finalMessages});

  final CourtVerdict? verdict;
  final List<ConversationMessage>? finalMessages;

  @override
  ConsumerState<VerdictScreen> createState() => _VerdictScreenState();
}

class _VerdictScreenState extends ConsumerState<VerdictScreen> {
  final GlobalKey _shareCardBoundaryKey = GlobalKey();
  bool _isSharingCard = false;

  RenderRepaintBoundary? _resolveShareCardBoundary() {
    final renderObject = _shareCardBoundaryKey.currentContext
        ?.findRenderObject();
    if (renderObject is RenderRepaintBoundary) {
      return renderObject;
    }
    return null;
  }

  Future<Uint8List> _renderShareCardPng() async {
    if (!mounted) {
      throw StateError('Screen is not mounted.');
    }

    await WidgetsBinding.instance.endOfFrame;

    var boundary = _resolveShareCardBoundary();
    if (boundary == null) {
      throw StateError('Share card is not ready yet.');
    }

    if (boundary.debugNeedsPaint) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      await WidgetsBinding.instance.endOfFrame;
      boundary = _resolveShareCardBoundary();
      if (boundary == null) {
        throw StateError('Share card render boundary is unavailable.');
      }
    }

    final image = await boundary.toImage(pixelRatio: 3.0);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('PNG conversion failed.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _shareCard() async {
    if (_isSharingCard) return;

    setState(() {
      _isSharingCard = true;
    });

    try {
      final pngBytes = await _renderShareCardPng();
      if (kIsWeb) {
        await downloadShareCardPng(
          pngBytes,
          fileName: 'love_court_verdict.png',
        );
      } else {
        await shareShareCardPng(pngBytes, fileName: 'love_court_verdict.png');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to render share card. Try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSharingCard = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verdictAsync = widget.verdict != null
        ? AsyncValue<CourtVerdict?>.data(widget.verdict)
        : ref.watch(verdictProvider);

    return verdictAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(body: Center(child: Text('Error: $error'))),
      data: (verdict) {
        if (verdict == null) {
          return const Scaffold(
            body: Center(child: Text('No verdict available.')),
          );
        }

        final heatColor = AppTheme.heatLevelColor(verdict.heatLevel);

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            title: const Text(AppStringsKo.verdictAppBarTitle),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                onPressed: () {
                  ref.read(conversationMessagesProvider.notifier).clear();
                  ref.read(verdictProvider.notifier).reset();
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: const Icon(Icons.close),
              )
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                // 1. Character Avatar (Top Center)
                const CharacterAvatar(type: CharacterType.judge, size: 88),
                const SizedBox(height: 16),

                // 2. The Main Verdict Card (Unified Design)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: heatColor.withOpacity(0.3), width: 1),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        heatColor.withOpacity(0.05),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: heatColor.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: heatColor,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(23),
                            topRight: Radius.circular(23),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.gavel_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'LOVE Court',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                verdict.heatLevel.label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // RED Mode Banner (Inside Card due to strict structure)
                            if (verdict.isRedMode) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 20),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        AppStringsKo.verdictRedModeBanner,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.red.shade900,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Judge Summary
                            _SectionTitle(
                              text: AppStringsKo.verdictSectionSummary,
                              color: heatColor,
                              theme: theme,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              verdict.judgeSummary,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 24),
                            
                            // Applied Articles
                            if (verdict.matchedArticles.isNotEmpty) ...[
                              _SectionTitle(
                                text: AppStringsKo.verdictSectionArticles,
                                color: heatColor,
                                theme: theme,
                              ),
                              const SizedBox(height: 8),
                              ...verdict.matchedArticles.map((article) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '• ${AppStringsKo.getMongyiLawTitle(article.id)}',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        AppStringsKo.getMongyiLawDescription(article.id),
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 24),
                            ],
                            
                            // Suggestions
                            if (verdict.mediationSuggestions.isNotEmpty) ...[
                              _SectionTitle(
                                text: AppStringsKo.verdictSectionSuggestions,
                                color: heatColor,
                                theme: theme,
                              ),
                              const SizedBox(height: 8),
                              ...verdict.mediationSuggestions.map((suggestion) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('💡', style: TextStyle(fontSize: 14)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          suggestion,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 24),
                            ],
                            
                            // Judge Comment (Footer Box)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: heatColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.format_quote_rounded, color: heatColor, size: 20),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppStringsKo.verdictSectionJudgeComment,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: heatColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    verdict.judgeComment,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // 3. Share Preview (Hidden/Small text) & Buttons
                Text(
                  '이미지 미리보기',
                  style: theme.textTheme.labelSmall?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Center(
                  child: RepaintBoundary(
                    key: _shareCardBoundaryKey,
                    // We generate a specifically sized ShareCard for export, separate from the screen UI
                    child: ShareCard(verdict: verdict),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _isSharingCard ? null : _shareCard,
                    icon: _isSharingCard
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.share_rounded),
                    label: Text(AppStringsKo.verdictButtonShare),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    ref.read(conversationMessagesProvider.notifier).clear();
                    ref.read(verdictProvider.notifier).reset();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text(AppStringsKo.verdictButtonHome),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.text,
    required this.color,
    required this.theme,
  });

  final String text;
  final Color color;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
