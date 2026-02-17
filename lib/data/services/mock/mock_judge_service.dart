import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/constants/tone_policy.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';
import 'package:love_court/data/models/court_verdict.dart';
import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/interfaces/judge_service.dart';

/// Mock implementation of [JudgeService] for development.
///
/// Generates deterministic verdicts based on the engine result
/// without requiring an LLM API call. Follows the same tone
/// policy constraints as the production implementation.
///
/// Respects the [redMode] flag passed from the UseCase —
/// does NOT infer red mode independently.
class MockJudgeService implements JudgeService {
  static const _simulatedDelay = Duration(milliseconds: 1200);

  @override
  Future<CourtVerdict> generateVerdict({
    required EngineResult engineResult,
    required PreParserResult parserResult,
    required bool redMode,
  }) async {
    await Future<void>.delayed(_simulatedDelay);

    // RED mode: bypass normal verdict generation.
    // Uses the authoritative redMode flag from UseCase, not self-inference.
    if (redMode) {
      return _generateRedModeVerdict(engineResult);
    }

    return _generateNormalVerdict(engineResult, parserResult);
  }

  CourtVerdict _generateRedModeVerdict(EngineResult engineResult) {
    // In RED mode: no humor, no detailed analysis, pure de-escalation.
    final globalArticles = engineResult.matchedArticlesGlobal
        .map((m) => m.article)
        .toList();

    return CourtVerdict(
      heatLevel: HeatLevel.red,
      isRedMode: true,
      matchedArticles: globalArticles,
      judgeSummary: AppStringsKo.mockJudgeRedSummary,
      mediationSuggestions: AppStringsKo.mockJudgeRedSuggestions,
      judgeComment: AppStringsKo.mockJudgeRedComment,
      redModeMessage: AppStringsKo.mockJudgeRedBanner,
    );
  }

  CourtVerdict _generateNormalVerdict(
    EngineResult engineResult,
    PreParserResult parserResult,
  ) {
    final globalArticles = engineResult.matchedArticlesGlobal
        .map((m) => m.article)
        .toList();
    final heatLevel = engineResult.heatLevel;

    // Build summary from matched articles.
    final summaryParts = <String>[];
    for (final matched in engineResult.matchedArticlesGlobal) {
      final title = AppStringsKo.getMongyiLawTitle(matched.article.id);
      summaryParts.add(
        AppStringsKo.mockJudgeSummaryPattern.replaceAll('{title}', title),
      );
    }
    if (summaryParts.isEmpty) {
      summaryParts.add(AppStringsKo.mockJudgeSummaryCalm);
    }

    // Build mediation suggestions from triggered articles + closing article.
    final suggestions = globalArticles
        .map((a) => AppStringsKo.getMongyiLawHint(a.id))
        .toList();
    // Always include Article 6 (closing principle) hint.
    suggestions.add(AppStringsKo.getMongyiLawHint(MongyiLaw.closingArticle.id));

    if (suggestions.length == 1) {
      // Only the closing principle — add a positive note.
      suggestions.insert(
        0,
        AppStringsKo.mockJudgeClosingPositive,
      );
    }

    final courtMessage = AppStringsKo.getHeatLevelMessage(heatLevel.label);

    // Select closing based on heat level.
    // TonePolicy closings are still English? We should probably just use the localized message + a simple closing.
    // Since TonePolicy is English, let's just stick to courtMessage for MVP consistency.
    // Or map some simple Korean closings. For now, let's keep it simple with just courtMessage
    // or add a generic Korean closing.
    // Actually, looking at AppStringsKo.getHeatLevelMessage, it serves as a full sentence.
    
    return CourtVerdict(
      heatLevel: heatLevel,
      isRedMode: false,
      matchedArticles: globalArticles,
      judgeSummary: summaryParts.join('\n'), // Use newline for better readability
      mediationSuggestions: suggestions,
      judgeComment: courtMessage,
    );
  }
}
