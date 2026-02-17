import 'package:flutter/foundation.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';

/// Parses pasted KakaoTalk-like plain text into [ConversationMessage]s.
///
/// Supported MVP formats:
/// - `<name> [오전/오후 hh:mm] message`
/// - No-name line list fallback (alternating A/B)
class KakaoTextParser {
  const KakaoTextParser();

  static final RegExp _headerPattern = RegExp(
    r'^(.+?)\s*\[(오전|오후|AM|PM|am|pm)\s*(\d{1,2})\s*:\s*(\d{1,2})\]\s*(.*)$',
  );
  static final RegExp _speakerPrefixPattern = RegExp(
    r'^(?:(party)\s*)?([ab])\s*[:：]\s*(.*)$',
    caseSensitive: false,
  );

  List<ConversationMessage> parse(String raw) {
    final lines = raw.split(RegExp(r'\r?\n'));

    final results = <ConversationMessage>[];
    final participantRoles = <String, ConversationRole>{};

    _PendingMessage? pending;
    var headerFormatDetected = false;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        continue;
      }

      final match = _headerPattern.firstMatch(trimmed);
      if (match != null) {
        headerFormatDetected = true;
        _flushPending(results, pending);

        final name = match.group(1)!.trim();
        final meridiem = match.group(2)!.trim();
        final hourRaw = int.tryParse(match.group(3) ?? '');
        final minuteRaw = int.tryParse(match.group(4) ?? '');
        final firstText = (match.group(5) ?? '').trim();

        final role = _roleForParticipant(name, participantRoles);
        final timestamp = _timestampFromTime(
          meridiem: meridiem,
          hourRaw: hourRaw,
          minuteRaw: minuteRaw,
          fallbackIndex: results.length,
        );

        pending = _PendingMessage(
          role: role,
          timestamp: timestamp,
          lines: firstText.isEmpty ? <String>[] : <String>[firstText],
        );
        continue;
      }

      if (headerFormatDetected) {
        if (pending == null) {
          continue;
        }
        pending.lines.add(trimmed);
        continue;
      }

      // Fallback: optional "A:" / "B:" labels, else alternate A/B.
      var fallbackRole = results.length.isEven
          ? ConversationRole.partyA
          : ConversationRole.partyB;
      var fallbackText = trimmed;
      final speakerPrefix = _speakerPrefixPattern.firstMatch(trimmed);
      if (speakerPrefix != null) {
        final partyWord = speakerPrefix.group(1)?.toLowerCase();
        final partyLetter = speakerPrefix.group(2)?.toUpperCase();
        if (partyWord == null || partyWord == 'party') {
          fallbackRole = partyLetter == 'A'
              ? ConversationRole.partyA
              : ConversationRole.partyB;
          fallbackText = (speakerPrefix.group(3) ?? '').trim();
        }
      }

      if (fallbackText.isEmpty) {
        continue;
      }

      results.add(
        ConversationMessage(
          role: fallbackRole,
          text: fallbackText,
          timestamp: DateTime(2025, 1, 1, 0, results.length, 0),
        ),
      );
    }

    _flushPending(results, pending);

    if (kDebugMode && participantRoles.isNotEmpty) {
      for (final entry in participantRoles.entries) {
        debugPrint(
          '[KAKAO_PARSER] participant="${entry.key}" -> ${entry.value.label}',
        );
      }
    }
    if (kDebugMode) {
      debugPrint('[KAKAO_PARSER] parsed_messages=${results.length}');
    }

    return results;
  }

  ConversationRole _roleForParticipant(
    String name,
    Map<String, ConversationRole> participantRoles,
  ) {
    final existing = participantRoles[name];
    if (existing != null) return existing;

    ConversationRole role;
    if (participantRoles.isEmpty) {
      role = ConversationRole.partyA;
    } else if (participantRoles.length == 1) {
      role = ConversationRole.partyB;
    } else {
      role = ConversationRole.partyA;
      if (kDebugMode) {
        debugPrint(
          '[KAKAO_PARSER] extra participant="$name" mapped to Party A (MVP fallback)',
        );
      }
    }

    participantRoles[name] = role;
    return role;
  }

  DateTime _timestampFromTime({
    required String meridiem,
    required int? hourRaw,
    required int? minuteRaw,
    required int fallbackIndex,
  }) {
    if (hourRaw == null || minuteRaw == null) {
      return DateTime(2025, 1, 1, 0, fallbackIndex, 0);
    }

    var hour = hourRaw.clamp(0, 23);
    final minute = minuteRaw.clamp(0, 59);

    final marker = meridiem.toLowerCase();
    final isAm = marker == '오전' || marker == 'am';
    final isPm = marker == '오후' || marker == 'pm';

    if (isAm && hour == 12) hour = 0;
    if (isPm && hour < 12) hour += 12;

    return DateTime(2025, 1, 1, hour, minute, 0);
  }

  void _flushPending(List<ConversationMessage> out, _PendingMessage? pending) {
    if (pending == null) return;

    final text = pending.lines.join('\n').trim();
    if (text.isEmpty) return;

    out.add(
      ConversationMessage(
        role: pending.role,
        text: text,
        timestamp: pending.timestamp,
      ),
    );
  }
}

class _PendingMessage {
  _PendingMessage({
    required this.role,
    required this.timestamp,
    required this.lines,
  });

  final ConversationRole role;
  final DateTime timestamp;
  final List<String> lines;
}
