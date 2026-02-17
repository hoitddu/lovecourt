import 'package:flutter_test/flutter_test.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/enums/mongyi_law.dart';
import 'package:love_court/data/models/engine_result.dart';
import 'package:love_court/data/models/pre_parser_result.dart';
import 'package:love_court/data/services/mock/mock_judge_service.dart';

void main() {
  late MockJudgeService judgeService;

  setUp(() {
    judgeService = MockJudgeService();
  });

  test('generateVerdict returns localized strings for Green heat', () async {
    final verdict = await judgeService.generateVerdict(
      engineResult: const EngineResult(
        heatLevel: HeatLevel.green,
        isRedMode: false,
        matchedArticlesGlobal: [],
        matchedArticlesBySpeaker: {},
        structuredNotes: '',
      ),
      parserResult: const PreParserResult(
        signals: [],
        conversationSummary: '',
        dominantEmotions: [],
      ),
      redMode: false,
    );

    expect(verdict.judgeComment, contains('법정은 두 분의 차분한 대화를 존중합니다.'));
    expect(verdict.judgeSummary, AppStringsKo.mockJudgeSummaryCalm);
    expect(verdict.mediationSuggestions.first, AppStringsKo.mockJudgeClosingPositive);
  });

  test('generateVerdict returns localized strings for Matched Articles', () async {
    final verdict = await judgeService.generateVerdict(
      engineResult: const EngineResult(
        heatLevel: HeatLevel.yellow,
        isRedMode: false,
        matchedArticlesGlobal: [
          MatchedArticle(
            article: MongyiLaw.article4,
            triggeringSignals: [],
          ),
        ],
        matchedArticlesBySpeaker: {},
        structuredNotes: '',
      ),
      parserResult: const PreParserResult(
        signals: [],
        conversationSummary: '',
        dominantEmotions: [],
      ),
      redMode: false,
    );
    
    // Check Summary
    final expectedTitle = AppStringsKo.getMongyiLawTitle(MongyiLaw.article4.id);
    expect(verdict.judgeSummary, contains("법정은 '$expectedTitle'에 해당하는 대화 패턴을 발견했습니다."));
    
    // Check Suggestions
    final expectedHint = AppStringsKo.getMongyiLawHint(MongyiLaw.article4.id);
    expect(verdict.mediationSuggestions, contains(expectedHint));
  });

  test('generateVerdict returns localized strings for Red Mode', () async {
    final verdict = await judgeService.generateVerdict(
      engineResult: const EngineResult(
        heatLevel: HeatLevel.red,
        isRedMode: true,
        matchedArticlesGlobal: [],
        matchedArticlesBySpeaker: {},
        structuredNotes: '',
      ),
      parserResult: const PreParserResult(
        signals: [],
        conversationSummary: '',
        dominantEmotions: [],
      ),
      redMode: true,
    );

    expect(verdict.judgeSummary, AppStringsKo.mockJudgeRedSummary);
    expect(verdict.redModeMessage, AppStringsKo.mockJudgeRedBanner);
    expect(verdict.judgeComment, AppStringsKo.mockJudgeRedComment);
    expect(verdict.mediationSuggestions, AppStringsKo.mockJudgeRedSuggestions);
  });
}
