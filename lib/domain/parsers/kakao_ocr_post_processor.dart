import 'package:flutter/foundation.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/ocr_line.dart';

/// Post-processes structured OCR output (lines + bounding boxes) from a
/// KakaoTalk screenshot into clean [ConversationMessage] bubbles.
///
/// Pipeline:
///   1. Filter out time/date/UI lines
///   2. Merge multi-line bubbles into blocks (alignment-aware)
///   3. Remove speaker-name headers
///   4. Remove center-aligned date separators that slipped through
///   5. Assign Party A / B by horizontal alignment
class KakaoOcrPostProcessor {
  const KakaoOcrPostProcessor();

  // ── Regex patterns for non-message lines ────────────────────────────

  /// Pure time lines: "오후 2:57", "오전 11:30", "2:57", "PM 3:00"
  static final RegExp _timePattern = RegExp(
    r'^(오전|오후|AM|PM|am|pm)?\s*\d{1,2}\s*:\s*\d{2}\s*(오전|오후|AM|PM|am|pm)?$',
  );

  /// Date separator lines (aggressive): contains 년+월+일 anywhere.
  /// Handles OCR spacing like "2022 년 7 월 18 일 월요일".
  static final RegExp _datePattern = RegExp(
    r'\d{4}\s*년\s*\d{1,2}\s*월\s*\d{1,2}\s*일',
  );

  /// Read receipt counts: just a number like "1" next to bubbles.
  static final RegExp _readReceiptPattern = RegExp(r'^\d{1,2}$');

  /// KakaoTalk UI elements that are never message content.
  static final RegExp _uiElementPattern = RegExp(
    r'^(읽지\s*않음|사진|동영상|이모티콘|삭제된\s*메시지|Voice\s*Talk|보이스톡|영상통화)$',
  );

  /// Day-of-week suffixes that appear in date separator lines.
  static final RegExp _dayOfWeekPattern = RegExp(
    r'^(월요일|화요일|수요일|목요일|금요일|토요일|일요일)$',
  );

  /// Entry point.
  ///
  /// Returns a [PostProcessResult] containing final messages and debug stats.
  PostProcessResult postProcessOcr({
    required List<OcrLine> lines,
    required int imageWidth,
    required int imageHeight,
  }) {
    if (lines.isEmpty || imageWidth <= 0 || imageHeight <= 0) {
      return const PostProcessResult(
        messages: [],
        rawLineCount: 0,
        filteredLineCount: 0,
        blockCount: 0,
        finalMessageCount: 0,
      );
    }

    // 1) Filter non-message lines.
    final filtered = _filterLines(lines);
    if (kDebugMode) {
      debugPrint(
        '[OCR_POST] after filter: ${filtered.length}/${lines.length} lines',
      );
    }

    // 2) Sort by reading order (yMin then xMin).
    final sorted = List<OcrLine>.from(filtered)
      ..sort((a, b) {
        final cmp = a.yMin.compareTo(b.yMin);
        return cmp != 0 ? cmp : a.xMin.compareTo(b.xMin);
      });

    // 3) Merge into bubble blocks (alignment-aware).
    final blocks = _mergeBlocks(sorted, imageWidth, imageHeight);
    if (kDebugMode) {
      debugPrint('[OCR_POST] merged blocks: ${blocks.length}');
    }

    // 4) Remove speaker-name headers.
    final afterHeaders =
        _removeSpeakerHeaders(blocks, imageWidth, imageHeight);
    if (kDebugMode) {
      debugPrint(
        '[OCR_POST] after speaker removal: ${afterHeaders.length}/${blocks.length}',
      );
    }

    // 5) Remove center-aligned date/UI blocks that slipped through.
    final cleaned = _removeCenterDateBlocks(afterHeaders, imageWidth);
    if (kDebugMode) {
      debugPrint(
        '[OCR_POST] after center-date removal: ${cleaned.length}/${afterHeaders.length}',
      );
    }

    // 6) Assign roles and build messages.
    final messages = <ConversationMessage>[];
    for (var i = 0; i < cleaned.length; i++) {
      final block = cleaned[i];
      final centerX = (block.xMin + block.xMax) / 2;
      final role = centerX < imageWidth * 0.5
          ? ConversationRole.partyA
          : ConversationRole.partyB;

      messages.add(
        ConversationMessage(
          role: role,
          text: block.text,
          timestamp: DateTime(2025, 1, 1, 0, i, 0),
        ),
      );
    }

    if (kDebugMode) {
      debugPrint('[OCR_POST] final messages: ${messages.length}');
    }

    return PostProcessResult(
      messages: messages,
      rawLineCount: lines.length,
      filteredLineCount: filtered.length,
      blockCount: blocks.length,
      finalMessageCount: messages.length,
    );
  }

  // ── Step 1: Filter ──────────────────────────────────────────────────

  List<OcrLine> _filterLines(List<OcrLine> lines) {
    return lines.where((line) {
      final text = line.text.trim();
      if (text.isEmpty) return false;
      if (_timePattern.hasMatch(text)) return false;
      if (_datePattern.hasMatch(text)) return false;
      if (_readReceiptPattern.hasMatch(text)) return false;
      if (_uiElementPattern.hasMatch(text)) return false;
      if (_dayOfWeekPattern.hasMatch(text)) return false;
      return true;
    }).toList();
  }

  // ── Step 2: Merge into blocks (alignment-aware) ───────────────────

  List<_BubbleBlock> _mergeBlocks(
    List<OcrLine> lines,
    int imageWidth,
    int imageHeight,
  ) {
    if (lines.isEmpty) return const [];

    // Adaptive vertical gap threshold: ~1.5% of image height, min 10px.
    final maxGap = (imageHeight * 0.015).clamp(10.0, 40.0);
    final midX = imageWidth * 0.5;

    final blocks = <_BubbleBlock>[];
    var current = _BubbleBlock.fromLine(lines[0]);

    for (var i = 1; i < lines.length; i++) {
      final line = lines[i];
      final verticalGap = line.yMin - current.yMax;
      final overlap = _horizontalOverlapRatio(current, line);

      // Alignment-aware: both must be on same side (left or right).
      // Exception: if the line is mostly contained within the block's x range
      // (high overlap), it's a wrapped continuation line – skip side check.
      final currentCenter = (current.xMin + current.xMax) / 2;
      final lineCenter = (line.xMin + line.xMax) / 2;
      final sameSide =
          (currentCenter < midX && lineCenter < midX) ||
          (currentCenter >= midX && lineCenter >= midX);

      // A narrow wrapped line (e.g. "징") may have its center on the
      // opposite side, but it clearly belongs to the block above if it
      // overlaps horizontally and is contained within the block's x range.
      final lineContainedInBlock =
          line.xMin >= current.xMin - 20 && line.xMax <= current.xMax + 20;

      if (verticalGap <= maxGap &&
          verticalGap >= -maxGap &&
          overlap >= 0.3 &&
          (sameSide || lineContainedInBlock)) {
        current.addLine(line);
      } else {
        blocks.add(current);
        current = _BubbleBlock.fromLine(line);
      }
    }
    blocks.add(current);

    return blocks;
  }

  double _horizontalOverlapRatio(_BubbleBlock block, OcrLine line) {
    final overlapStart = block.xMin > line.xMin ? block.xMin : line.xMin;
    final overlapEnd = block.xMax < line.xMax ? block.xMax : line.xMax;
    final overlap = overlapEnd - overlapStart;
    if (overlap <= 0) return 0.0;

    final blockWidth = block.xMax - block.xMin;
    final lineWidth = line.xMax - line.xMin;
    final minWidth = blockWidth < lineWidth ? blockWidth : lineWidth;
    if (minWidth <= 0) return 0.0;

    return overlap / minWidth;
  }

  // ── Step 3: Remove speaker-name headers ────────────────────────────

  List<_BubbleBlock> _removeSpeakerHeaders(
    List<_BubbleBlock> blocks,
    int imageWidth,
    int imageHeight,
  ) {
    if (blocks.length <= 1) return blocks;

    // Header gap threshold: must be generous enough for various image sizes.
    // Real data shows gaps of ~40px on 694px-height images (5.8%).
    final maxHeaderGap = (imageHeight * 0.08).clamp(30.0, 120.0);

    final result = <_BubbleBlock>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];

      // Check if this block looks like a speaker-name header.
      if (_isSpeakerHeader(block, blocks, i, imageWidth, maxHeaderGap)) {
        if (kDebugMode) {
          debugPrint('[OCR_POST] removing speaker header: "${block.text}"');
        }
        continue;
      }
      result.add(block);
    }
    return result;
  }

  bool _isSpeakerHeader(
    _BubbleBlock block,
    List<_BubbleBlock> all,
    int index,
    int imageWidth,
    double maxHeaderGap,
  ) {
    // Must be short text (single name).
    if (block.text.length > 12) return false;

    // Must be left-aligned (Party A side, where names appear in KakaoTalk).
    if (block.xMin >= imageWidth * 0.35) return false;

    // Must have a following block that is also left-aligned, within gap threshold.
    if (index + 1 >= all.length) return false;
    final next = all[index + 1];
    final gap = next.yMin - block.yMax;
    if (gap < 0 || gap > maxHeaderGap) return false;
    if (next.xMin >= imageWidth * 0.45) return false;

    // Single-line block only.
    if (block.lineCount > 1) return false;

    return true;
  }

  // ── Step 4: Remove center-aligned date/UI blocks ──────────────────

  List<_BubbleBlock> _removeCenterDateBlocks(
    List<_BubbleBlock> blocks,
    int imageWidth,
  ) {
    return blocks.where((block) {
      final centerX = (block.xMin + block.xMax) / 2;
      final blockWidth = block.xMax - block.xMin;

      // Center-aligned: center is within 30% of image center AND block
      // doesn't span most of the width (avoids killing long messages).
      final isCentered =
          (centerX - imageWidth * 0.5).abs() < imageWidth * 0.15 &&
          blockWidth < imageWidth * 0.6;

      if (!isCentered) return true;

      // If centered AND looks like a date or day-of-week or short UI text.
      final text = block.text.trim();
      if (_datePattern.hasMatch(text)) {
        if (kDebugMode) {
          debugPrint('[OCR_POST] removing center date block: "$text"');
        }
        return false;
      }
      if (_dayOfWeekPattern.hasMatch(text)) {
        if (kDebugMode) {
          debugPrint('[OCR_POST] removing center day block: "$text"');
        }
        return false;
      }

      return true;
    }).toList();
  }
}

// ── Post-processing result with debug stats ──────────────────────────

class PostProcessResult {
  const PostProcessResult({
    required this.messages,
    required this.rawLineCount,
    required this.filteredLineCount,
    required this.blockCount,
    required this.finalMessageCount,
  });

  final List<ConversationMessage> messages;
  final int rawLineCount;
  final int filteredLineCount;
  final int blockCount;
  final int finalMessageCount;
}

// ── Internal bubble block model ───────────────────────────────────────

class _BubbleBlock {
  _BubbleBlock({
    required this.text,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.lineCount,
  });

  factory _BubbleBlock.fromLine(OcrLine line) {
    return _BubbleBlock(
      text: line.text.trim(),
      xMin: line.xMin,
      xMax: line.xMax,
      yMin: line.yMin,
      yMax: line.yMax,
      lineCount: 1,
    );
  }

  String text;
  int xMin;
  int xMax;
  int yMin;
  int yMax;
  int lineCount;

  void addLine(OcrLine line) {
    text = '$text\n${line.text.trim()}';
    if (line.xMin < xMin) xMin = line.xMin;
    if (line.xMax > xMax) xMax = line.xMax;
    if (line.yMin < yMin) yMin = line.yMin;
    if (line.yMax > yMax) yMax = line.yMax;
    lineCount++;
  }
}
