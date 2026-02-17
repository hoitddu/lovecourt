import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/data/services/implementations/conflict_engine_impl.dart';
import 'package:love_court/data/services/interfaces/conflict_engine_service.dart';
import 'package:love_court/data/services/interfaces/judge_service.dart';
import 'package:love_court/data/services/interfaces/pre_parser_service.dart';
import 'package:love_court/data/services/mock/mock_judge_service.dart';
import 'package:love_court/data/services/mock/mock_pre_parser_service.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';
import 'package:love_court/data/services/ocr/ocr_service_factory.dart';
import 'package:love_court/domain/usecases/analyze_conversation_usecase.dart';

/// Service layer providers.
///
/// All services are provided through interfaces, making it trivial
/// to swap mock implementations for production ones.
/// To switch to production: replace the mock factories below.

final preParserServiceProvider = Provider<PreParserService>((ref) {
  // TODO: Replace with production LLM implementation.
  return MockPreParserService();
});

final conflictEngineServiceProvider = Provider<ConflictEngineService>((ref) {
  // The engine has only one implementation — it's pure rules.
  return ConflictEngineImpl();
});

final judgeServiceProvider = Provider<JudgeService>((ref) {
  // TODO: Replace with production LLM implementation.
  return MockJudgeService();
});

final ocrServiceProvider = Provider<OcrService>((ref) {
  return createPlatformOcrService();
});

/// The orchestrating use case, wired to all three services.
final analyzeConversationUseCaseProvider = Provider<AnalyzeConversationUseCase>(
  (ref) {
    return AnalyzeConversationUseCase(
      preParser: ref.watch(preParserServiceProvider),
      conflictEngine: ref.watch(conflictEngineServiceProvider),
      judge: ref.watch(judgeServiceProvider),
    );
  },
);
