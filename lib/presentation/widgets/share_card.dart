import 'package:flutter/material.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/theme/app_theme.dart';
import 'package:love_court/data/models/court_verdict.dart';

/// SNS-safe share card for a verdict snapshot.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.verdict, this.width = 320});

  final CourtVerdict verdict;
  final double width;

  static const int _summaryMaxChars = 140; // Reduced for Korean
  static const int _suggestionMaxChars = 60;
  static const int _closingMaxChars = 100;
  static const int _maxSuggestions = 2;

  String _getHeatLabel(HeatLevel level) {
    switch (level) {
      case HeatLevel.green:
        return AppStringsKo.verdictHeatLabelGreen;
      case HeatLevel.yellow:
        return AppStringsKo.verdictHeatLabelYellow;
      case HeatLevel.orange:
        return AppStringsKo.verdictHeatLabelOrange;
      case HeatLevel.red:
        return AppStringsKo.verdictHeatLabelRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final heatColor = AppTheme.heatLevelColor(verdict.heatLevel);

    final articleHighlights = verdict.matchedArticles
        .take(3) // Limit to top 3
        .toList();
        
    final visibleSuggestions = _buildVisibleSuggestions(
      verdict.mediationSuggestions,
    );

    return Container(
      width: width,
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
        mainAxisSize: MainAxisSize.min,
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
                    _getHeatLabel(verdict.heatLevel),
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
                // Judge Summary
                _SectionTitle(text: AppStringsKo.verdictSectionSummary, color: heatColor, theme: theme),
                const SizedBox(height: 8),
                Text(
                  _trimForCard(verdict.judgeSummary, _summaryMaxChars),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Applied Articles
                if (articleHighlights.isNotEmpty) ...[
                  _SectionTitle(text: AppStringsKo.verdictSectionArticles, color: heatColor, theme: theme),
                  const SizedBox(height: 8),
                  ...articleHighlights.map(
                    (article) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${AppStringsKo.getMongyiLawTitle(article.id)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                
                // Suggestions
                if (visibleSuggestions.isNotEmpty) ...[
                  _SectionTitle(text: AppStringsKo.verdictSectionSuggestions, color: heatColor, theme: theme),
                  const SizedBox(height: 8),
                  ...visibleSuggestions.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('💡', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _trimForCard(s, _suggestionMaxChars),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                
                // Judge Comment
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
                        _trimForCard(verdict.judgeComment, _closingMaxChars),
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
                
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    AppStringsKo.shareCardFooter,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _trimForCard(String text, int maxChars) {
    if (text.length <= maxChars) {
      return text;
    }
    return '${text.substring(0, maxChars).trimRight()}...';
  }

  List<String> _buildVisibleSuggestions(List<String> suggestions) {
    var cleaned = suggestions
        .where((s) => s.trim().isNotEmpty)
        .take(_maxSuggestions)
        .toList();

    if (cleaned.isEmpty) {
        // Fallback suggestions in Korean if none provided
        cleaned = [
            '상대방의 말을 끝까지 들어주세요.',
            '잠시 시간을 갖고 감정을 가라앉히세요.',
        ];
    }
    return cleaned;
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
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
