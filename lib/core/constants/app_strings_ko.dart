/// Centralized Korean strings for LOVE Court.
///
/// Tone Guide:
/// - 70% Playful (Cute, Courtroom roleplay)
/// - 30% Sincere (Conflict resolution, Empathy)
/// - NO: "wrong", "guilty", "abuser", "punishment"
/// - YES: "observation", "temperature", "reconciliation", "suggestion"
abstract class AppStringsKo {
  // Common
  static const appTitle = 'LOVE Court';
  static const appSubtitle = '싸움은 감정적으로, 정리는 법정에서';
  static const confirm = '확인';
  static const cancel = '취소';
  static const errorGeneric = '오류가 발생했어요. 잠시 후 다시 시도해주세요.';

  // Home Screen
  static const homeTitle = 'LOVE Court';
  static const homeSubtitle = '싸우느라 지친 커플들을 위한\n귀여운 중재 법정 ⚖️';
  static const homeJudgeGreeting = '오늘의 사건, 접수해볼까요?';
  static const homeStartButton = '사건 접수하기';
  static const homeDisclaimer = '판결은 장난스럽게, 결론은 화해로.\n*심리 상담이나 법률 조언이 아닙니다.';

  // Input Screen
  static const inputAppBarTitle = '증거 자료 제출';
  static const inputSectionPaste = '카카오톡 대화 내용';
  static const inputPasteHint = '여기에 대화를 붙여넣어주세요.\n(날짜 포함 전체 내용을 복사하면 더 좋아요!)';
  static const inputButtonParse = '분리해서 검토하기';
  static const inputSectionOcr = '또는 캡처 이미지로 제출';
  static const inputButtonOcrWeb = '캡처 업로드 (OCR)';
  static const inputButtonOcrMobile = '이미지 선택 (OCR)';
  static const inputOcrWebNote = '💡 웹 버전은 OCR 속도가 조금 느릴 수 있어요.\n가능하다면 텍스트 복사/붙여넣기가 더 정확해요!';
  static const inputRoleToggleA = 'A님 (본인)';
  static const inputRoleToggleB = 'B님 (상대방)';
  static const inputHintManual = '%s의 입장에서 입력...';

  // Review Screen
  static const reviewAppBarTitle = '증거 정리';
  static const reviewGuide = '분석에 불필요한 메시지는 삭제하거나,\n말풍선을 눌러 내용을 수정해주세요.';
  static const reviewSummaryCount = '총 %d개 메시지';
  static const reviewButtonAnalyze = '법정 심리 시작';

  // Analyzing Screen
  static const analyzingTitle = '심리 중...';
  static const analyzingLoadingMessages = [
    '판사님이 안경을 닦고 있습니다...',
    '서기가 기록을 정리하는 중입니다...',
    '감정은 잠시 보류, 사실만 확인 중...',
    '두 분의 진심을 찾는 중이에요...',
    '기록은 정확하게, 판결은 부드럽게...',
  ];

  // Verdict Screen
  static const verdictAppBarTitle = 'LOVE Court 조정 요약';
  static const verdictHeatLabelGreen = '평화로움 🌿';
  static const verdictHeatLabelYellow = '약간 뜨거움 🔥';
  static const verdictHeatLabelOrange = '과열 주의 🚨';
  static const verdictHeatLabelRed = '긴급 냉각 필요 🧊';
  
  static const verdictSectionSummary = '사건 요약';
  static const verdictSectionArticles = '적용 법 조항';
  static const verdictSectionSuggestions = '조정 권고';
  static const verdictSectionJudgeComment = '판사님의 한 마디';
  
  static const verdictRedModeBanner = '지금은 대화가 너무 뜨거워요!\n잠시 멈추고 서로의 마음을 식혀주세요.';
  
  static const verdictButtonShare = '한 장으로 공유하기';
  static const verdictButtonHome = '처음으로 돌아가기';

  // Share Card
  static const shareCardFooter = 'For fun & reconciliation. Not legal advice.';

  // Mongyi Law Titles (Mapping)
  static String getMongyiLawTitle(String id) {
    switch (id) {
      case 'ART-001': return '제1조 응답 고려법';
      case 'ART-002': return '제2조 감정 확인 의무';
      case 'ART-003': return '제3조 과거 종결령';
      case 'ART-004': return '제4조 표현 온도 조례';
      case 'ART-005': return '제5조 독심술 금지법';
      case 'ART-006': return '제6조 관계 보존 우선 원칙';
      default: return '기타 조항';
    }
  }

  // Mongyi Law Descriptions (Mapping)
  static String getMongyiLawDescription(String id) {
    switch (id) {
      case 'ART-001': return '대답이 없거나 너무 짧으면 상대방은 외로워요.';
      case 'ART-002': return '넘겨짚지 말고 물어봐주세요. "정말 그랬어?"';
      case 'ART-003': return '지나간 일은 지나간 대로, 지금 이야기에 집중해요.';
      case 'ART-004': return '목소리가 높아지면 귀는 닫힙니다. 온도를 낮춰주세요.';
      case 'ART-005': return '말하지 않아도 알 것이라는 기대는 오해를 낳습니다.';
      case 'ART-006': return '무엇보다 중요한 건, 두 사람의 관계를 지키는 것입니다.';
      default: return '';
    }
  }

  // Mongyi Law Mediation Hints (Mapping)
  static String getMongyiLawHint(String id) {
    switch (id) {
      case 'ART-001': return '보내는 모든 메시지는 손을 내미는 것과 같습니다. 짧은 대답이라도 그 손을 잡아주세요.';
      case 'ART-002': return '상대의 감정을 넘겨짚기보다, 솔직하게 물어봐주세요.\n"정말 그런 마음이었어?"';
      case 'ART-003': return '오래된 상처는 새로운 치유가 필요합니다.\n과거는 잠시 접어두고, 지금 이 순간의 이야기에 집중해주세요.';
      case 'ART-004': return '목소리가 커진다는 건 마음이 다치기 쉽다는 신호입니다.\n온도를 낮추면 서로의 진심이 더 잘 들릴 거예요.';
      case 'ART-005': return '사랑하는 사이라도 독심술은 불가능합니다.\n원하는 것을 말로 표현하는 건 약한 게 아니라, 명확한 거예요.';
      case 'ART-006': return '사랑은 말싸움에서 이기는 게 아니라,\n힘들 때도 서로를 선택하는 것입니다.';
      default: return '잠시 숨을 고르고, 서로의 마음을 들여다보세요.';
    }
  }

  // Heat Level Court Messages (Mapping)
  static String getHeatLevelMessage(String label) {
    if (label == 'Peaceful' || label == verdictHeatLabelGreen) return '법정은 두 분의 차분한 대화를 존중합니다.';
    if (label == 'Warming Up' || label == verdictHeatLabelYellow) return '법정은 감정의 온도가 조금씩 오르고 있음을 감지했습니다.';
    if (label == 'Heated' || label == verdictHeatLabelOrange) return '법정은 두 분 모두 잠시 숨을 고르시길 권합니다.';
    if (label == 'Critical' || label == verdictHeatLabelRed) return '지금은 대화를 멈추고 서로를 보호해야 할 때입니다.';
    return '법정은 두 분을 응원합니다.';
  }

  // Mock Judge Service Templates
  static const mockJudgeSummaryPattern = "법정은 '{title}'에 해당하는 대화 패턴을 발견했습니다.";
  static const mockJudgeSummaryCalm = "법정은 두 분 사이에 차분한 교류가 오갔음을 확인했습니다.";
  
  static const mockJudgeRedSummary = 
      "감정이 한계점에 도달했음을 감지했습니다.\n지금은 잘잘못을 따질 때가 아니라, 서로를 보호해야 할 때입니다.";
  
  static const mockJudgeRedSuggestions = [
    "이 대화에서 20분만 떨어져 있어보세요.",
    "다시 말하기 전에, 깊게 5번 숨을 쉬어보세요.",
    "상대방에게 고마운 점 하나를 적어보세요.",
    "'너는...' 대신 '나는...'으로 문장을 시작해보세요.",
  ];

  static const mockJudgeRedComment = 
      "이 법정은 두 분의 관계를 소중히 여깁니다.\n지금 가장 강한 행동은 잠시 멈추는 것입니다.";
      
  static const mockJudgeRedBanner = 
      "감정의 파도가 너무 높습니다.\n잠시 멈춰서 마음을 가라앉혀주세요.\n이 갈등이 두 분의 관계를 정의하지 않습니다.";

  static const mockJudgeClosingPositive = "계속해서 솔직하게 대화해주세요.\n지금도 충분히 잘하고 계십니다.";
}
