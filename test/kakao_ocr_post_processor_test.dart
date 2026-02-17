import 'package:flutter_test/flutter_test.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/ocr_line.dart';
import 'package:love_court/domain/parsers/kakao_ocr_post_processor.dart';

void main() {
  const processor = KakaoOcrPostProcessor();
  const imageWidth = 1080;
  const imageHeight = 2400;

  /// Helper to extract messages from PostProcessResult.
  List<dynamic> _run(List<OcrLine> lines) {
    final result = processor.postProcessOcr(
      lines: lines,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
    return result.messages;
  }

  group('KakaoOcrPostProcessor - time/date filtering', () {
    test('filters out pure time lines (오후 2:57)', () {
      final result = _run([
        const OcrLine(
            text: '오후 2:57', xMin: 250, xMax: 320, yMin: 100, yMax: 130),
        const OcrLine(
            text: '안녕하세요', xMin: 50, xMax: 300, yMin: 140, yMax: 180),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '안녕하세요');
    });

    test('filters out AM/PM time lines', () {
      final result = _run([
        const OcrLine(
            text: 'PM 3:00', xMin: 250, xMax: 320, yMin: 100, yMax: 130),
        const OcrLine(
            text: '오전 11:30', xMin: 250, xMax: 320, yMin: 200, yMax: 230),
        const OcrLine(
            text: '메시지 내용', xMin: 50, xMax: 300, yMin: 300, yMax: 340),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '메시지 내용');
    });

    test('filters out date separator lines', () {
      final result = _run([
        const OcrLine(
          text: '2022년 7월 18일 월요일',
          xMin: 200,
          xMax: 880,
          yMin: 50,
          yMax: 90,
        ),
        const OcrLine(text: '내용', xMin: 50, xMax: 200, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '내용');
    });

    test('filters out date lines even if not at start of text', () {
      final result = _run([
        const OcrLine(
          text: '--- 2022년 7월 18일 월요일 ---',
          xMin: 200,
          xMax: 880,
          yMin: 50,
          yMax: 90,
        ),
        const OcrLine(text: '내용', xMin: 50, xMax: 200, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '내용');
    });

    test('filters out date lines with OCR spaces (2022 년 7 월 18 일)', () {
      final result = _run([
        const OcrLine(
          text: '2022 년 7 월 18 일 월요일',
          xMin: 90,
          xMax: 246,
          yMin: 194,
          yMax: 207,
        ),
        const OcrLine(text: '내용', xMin: 50, xMax: 200, yMin: 300, yMax: 340),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '내용');
    });

    test('filters out read receipt numbers', () {
      final result = _run([
        const OcrLine(text: '1', xMin: 300, xMax: 320, yMin: 100, yMax: 120),
        const OcrLine(
            text: '메시지', xMin: 50, xMax: 280, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '메시지');
    });

    test('filters out day-of-week lines', () {
      final result = _run([
        const OcrLine(
            text: '월요일', xMin: 400, xMax: 680, yMin: 50, yMax: 90),
        const OcrLine(
            text: '메시지', xMin: 50, xMax: 280, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '메시지');
    });

    test('filters out UI element lines', () {
      final result = _run([
        const OcrLine(
            text: '삭제된 메시지', xMin: 200, xMax: 500, yMin: 50, yMax: 90),
        const OcrLine(text: '사진', xMin: 200, xMax: 300, yMin: 100, yMax: 130),
        const OcrLine(
            text: '메시지', xMin: 50, xMax: 280, yMin: 200, yMax: 240),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '메시지');
    });
  });

  group('KakaoOcrPostProcessor - bubble merging', () {
    test('merges vertically adjacent lines with horizontal overlap', () {
      final result = _run([
        const OcrLine(
            text: '오늘 뭐해?', xMin: 50, xMax: 300, yMin: 100, yMax: 140),
        const OcrLine(
            text: '나 바빠', xMin: 60, xMax: 280, yMin: 145, yMax: 185),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '오늘 뭐해?\n나 바빠');
    });

    test('does NOT merge lines with large vertical gap', () {
      final result = _run([
        const OcrLine(
            text: 'First bubble',
            xMin: 50,
            xMax: 300,
            yMin: 100,
            yMax: 140),
        const OcrLine(
            text: 'Second bubble',
            xMin: 50,
            xMax: 300,
            yMin: 300,
            yMax: 340),
      ]);

      expect(result.length, 2);
      expect(result[0].text, 'First bubble');
      expect(result[1].text, 'Second bubble');
    });

    test('does NOT merge lines with no horizontal overlap', () {
      final result = _run([
        const OcrLine(
            text: 'Left side',
            xMin: 50,
            xMax: 200,
            yMin: 100,
            yMax: 140),
        const OcrLine(
            text: 'Right side',
            xMin: 800,
            xMax: 1000,
            yMin: 105,
            yMax: 145),
      ]);

      expect(result.length, 2);
    });

    test('does NOT merge lines on different sides (alignment-aware)', () {
      // Left bubble line and right bubble line at similar Y
      final result = _run([
        const OcrLine(
            text: 'Left msg', xMin: 50, xMax: 400, yMin: 100, yMax: 140),
        const OcrLine(
            text: 'Right msg', xMin: 700, xMax: 1030, yMin: 145, yMax: 185),
      ]);

      expect(result.length, 2);
      expect(result[0].text, 'Left msg');
      expect(result[1].text, 'Right msg');
    });

    test('merges wrapped continuation line even if center is on other side', () {
      // "키워드 를 잘 뽑..." is wide (x=299-850, center=574, right side)
      // "징" is narrow (x=293-327, center=310, left side) but contained in block
      final result = _run([
        const OcrLine(
            text: '키워드 를 잘 뽑 앙야 방문자수 도 늘고 그러',
            xMin: 299,
            xMax: 850,
            yMin: 281,
            yMax: 313),
        const OcrLine(
            text: '징', xMin: 293, xMax: 327, yMin: 323, yMax: 354),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '키워드 를 잘 뽑 앙야 방문자수 도 늘고 그러\n징');
    });

    test('merges multi-line bubble on same side', () {
      // Three lines of a left-side bubble (like "돈절약해\n결혼식할때까지\n제발요")
      final result = _run([
        const OcrLine(
            text: '돈절약해', xMin: 50, xMax: 300, yMin: 100, yMax: 140),
        const OcrLine(
            text: '결혼식할때까지', xMin: 50, xMax: 320, yMin: 145, yMax: 185),
        const OcrLine(
            text: '제발요', xMin: 50, xMax: 250, yMin: 190, yMax: 230),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '돈절약해\n결혼식할때까지\n제발요');
    });
  });

  group('KakaoOcrPostProcessor - alignment role assignment', () {
    test('left-aligned blocks become Party A', () {
      final result = _run([
        const OcrLine(
            text: 'Left msg', xMin: 50, xMax: 300, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].role, ConversationRole.partyA);
    });

    test('right-aligned blocks become Party B', () {
      final result = _run([
        const OcrLine(
            text: 'Right msg', xMin: 700, xMax: 1030, yMin: 100, yMax: 140),
      ]);

      expect(result.length, 1);
      expect(result[0].role, ConversationRole.partyB);
    });

    test('conversation with both parties assigns roles correctly', () {
      final result = _run([
        const OcrLine(text: '안녕', xMin: 50, xMax: 200, yMin: 100, yMax: 140),
        const OcrLine(
            text: '응 안녕', xMin: 700, xMax: 1030, yMin: 200, yMax: 240),
        const OcrLine(
            text: '뭐해?', xMin: 50, xMax: 200, yMin: 300, yMax: 340),
      ]);

      expect(result.length, 3);
      expect(result[0].role, ConversationRole.partyA);
      expect(result[1].role, ConversationRole.partyB);
      expect(result[2].role, ConversationRole.partyA);
    });
  });

  group('KakaoOcrPostProcessor - speaker header removal', () {
    test('removes short left-aligned name above left bubble', () {
      final result = _run([
        // Speaker name header
        const OcrLine(
            text: '엄마공주님♡', xMin: 50, xMax: 180, yMin: 80, yMax: 100),
        // Bubble message below (gap = 40px, within header detection range)
        const OcrLine(
            text: '돈절약해', xMin: 50, xMax: 300, yMin: 140, yMax: 180),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '돈절약해');
    });

    test('removes multi-word speaker name header', () {
      final result = _run([
        const OcrLine(
            text: '배불뚝 제이지', xMin: 50, xMax: 200, yMin: 80, yMax: 100),
        const OcrLine(
            text: '안녕하세요', xMin: 50, xMax: 300, yMin: 140, yMax: 180),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '안녕하세요');
    });

    test('does NOT remove long text as speaker header', () {
      final result = _run([
        const OcrLine(
          text: '이건 긴 텍스트라서 이름이 아니라 메시지입니다',
          xMin: 50,
          xMax: 400,
          yMin: 80,
          yMax: 110,
        ),
        const OcrLine(
            text: '다음 메시지', xMin: 50, xMax: 300, yMin: 120, yMax: 160),
      ]);

      expect(result.length, 1); // merged since close together
      expect(result[0].text.contains('이건 긴 텍스트'), true);
    });
  });

  group('KakaoOcrPostProcessor - center date block removal', () {
    test('removes center-aligned date separator block', () {
      final result = _run([
        // Center-aligned date that somehow survived line filter
        const OcrLine(
          text: '2022년 7월 18일',
          xMin: 350,
          xMax: 730,
          yMin: 50,
          yMax: 90,
        ),
        const OcrLine(
            text: '메시지', xMin: 50, xMax: 280, yMin: 200, yMax: 240),
      ]);

      expect(result.length, 1);
      expect(result[0].text, '메시지');
    });

    test('does NOT remove wide message that happens to be centered', () {
      // A long message that spans most of the width should be kept.
      final result = _run([
        const OcrLine(
          text: '이것은 아주 긴 메시지입니다 삭제되면 안됩니다',
          xMin: 50,
          xMax: 1030,
          yMin: 100,
          yMax: 140,
        ),
      ]);

      expect(result.length, 1);
    });
  });

  group('KakaoOcrPostProcessor - preserve tiny bubbles', () {
    test('preserves single-character right bubble like 넹', () {
      final result = _run([
        const OcrLine(
            text: '돈절약해', xMin: 50, xMax: 300, yMin: 100, yMax: 140),
        const OcrLine(
            text: '넹', xMin: 800, xMax: 870, yMin: 200, yMax: 240),
      ]);

      expect(result.length, 2);
      expect(result[1].text, '넹');
      expect(result[1].role, ConversationRole.partyB);
    });

    test('preserves short right bubble like ㅋㅋ', () {
      final result = _run([
        const OcrLine(
            text: 'ㅋㅋ', xMin: 850, xMax: 1020, yMin: 200, yMax: 240),
      ]);

      expect(result.length, 1);
      expect(result[0].text, 'ㅋㅋ');
      expect(result[0].role, ConversationRole.partyB);
    });

    test('preserves short left bubble like ㅇㅇ', () {
      final result = _run([
        const OcrLine(
            text: 'ㅇㅇ', xMin: 50, xMax: 150, yMin: 200, yMax: 240),
      ]);

      expect(result.length, 1);
      expect(result[0].text, 'ㅇㅇ');
      expect(result[0].role, ConversationRole.partyA);
    });
  });

  group('KakaoOcrPostProcessor - PostProcessResult stats', () {
    test('returns correct pipeline stats', () {
      final result = processor.postProcessOcr(
        lines: [
          const OcrLine(
              text: '오후 2:57',
              xMin: 250,
              xMax: 320,
              yMin: 100,
              yMax: 130),
          const OcrLine(
              text: '안녕', xMin: 50, xMax: 200, yMin: 200, yMax: 240),
          const OcrLine(
              text: '응', xMin: 700, xMax: 800, yMin: 300, yMax: 340),
        ],
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );

      expect(result.rawLineCount, 3);
      expect(result.filteredLineCount, 2); // time line filtered
      expect(result.blockCount, 2);
      expect(result.finalMessageCount, 2);
      expect(result.messages.length, 2);
    });
  });

  group('KakaoOcrPostProcessor - edge cases', () {
    test('empty lines returns empty messages', () {
      final result = processor.postProcessOcr(
        lines: const [],
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );

      expect(result.messages, isEmpty);
      expect(result.rawLineCount, 0);
    });

    test('zero image dimensions returns empty', () {
      final result = processor.postProcessOcr(
        lines: [
          const OcrLine(
              text: 'test', xMin: 0, xMax: 100, yMin: 0, yMax: 50),
        ],
        imageWidth: 0,
        imageHeight: 0,
      );

      expect(result.messages, isEmpty);
    });

    test('messages get incremental timestamps', () {
      final result = _run([
        const OcrLine(text: 'A', xMin: 50, xMax: 200, yMin: 100, yMax: 140),
        const OcrLine(text: 'B', xMin: 50, xMax: 200, yMin: 300, yMax: 340),
        const OcrLine(text: 'C', xMin: 50, xMax: 200, yMin: 500, yMax: 540),
      ]);

      for (var i = 0; i < result.length; i++) {
        expect(result[i].timestamp.minute, i);
      }
    });
  });

  group('KakaoOcrPostProcessor - real KakaoTalk scenarios', () {
    test('full conversation: speaker name + multi-line bubble + short reply',
        () {
      final result = _run([
        // Speaker name header (left)
        const OcrLine(
            text: '엄마공주님♡', xMin: 50, xMax: 180, yMin: 80, yMax: 100),
        // Multi-line left bubble
        const OcrLine(
            text: '돈절약해', xMin: 50, xMax: 300, yMin: 140, yMax: 170),
        const OcrLine(
            text: '결혼식할때까지', xMin: 50, xMax: 320, yMin: 175, yMax: 205),
        const OcrLine(
            text: '제발요', xMin: 50, xMax: 250, yMin: 210, yMax: 240),
        // Time label (filtered)
        const OcrLine(
            text: '오후 2:57', xMin: 310, xMax: 380, yMin: 220, yMax: 240),
        // Short right reply
        const OcrLine(
            text: '넹', xMin: 850, xMax: 920, yMin: 300, yMax: 340),
        // Time label (filtered)
        const OcrLine(
            text: '오후 2:58', xMin: 810, xMax: 845, yMin: 320, yMax: 340),
      ]);

      expect(result.length, 2);
      expect(result[0].text, '돈절약해\n결혼식할때까지\n제발요');
      expect(result[0].role, ConversationRole.partyA);
      expect(result[1].text, '넹');
      expect(result[1].role, ConversationRole.partyB);
    });

    test('date separator + two speakers alternating', () {
      final result = _run([
        // Date separator (should be filtered)
        const OcrLine(
          text: '2022년 7월 18일 월요일',
          xMin: 300,
          xMax: 780,
          yMin: 30,
          yMax: 60,
        ),
        // Speaker name A (should be removed as header)
        const OcrLine(
            text: '배불뚝 제이지', xMin: 50, xMax: 200, yMin: 100, yMax: 120),
        // Left bubble
        const OcrLine(
            text: '여보', xMin: 50, xMax: 200, yMin: 160, yMax: 195),
        // Right bubble
        const OcrLine(
            text: '응?', xMin: 850, xMax: 1000, yMin: 250, yMax: 285),
        // Left bubble
        const OcrLine(
            text: '사랑해', xMin: 50, xMax: 250, yMin: 340, yMax: 375),
      ]);

      expect(result.length, 3);
      expect(result[0].text, '여보');
      expect(result[0].role, ConversationRole.partyA);
      expect(result[1].text, '응?');
      expect(result[1].role, ConversationRole.partyB);
      expect(result[2].text, '사랑해');
      expect(result[2].role, ConversationRole.partyA);
    });
  });
}
