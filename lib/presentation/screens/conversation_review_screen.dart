import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/presentation/providers/service_providers.dart';
import 'package:love_court/presentation/screens/analyzing_screen.dart';
import 'package:love_court/presentation/screens/verdict_screen.dart';

class ConversationReviewScreen extends ConsumerStatefulWidget {
  const ConversationReviewScreen({
    super.key,
    required this.messages,
    this.rawLineCount,
    this.filteredLineCount,
    this.blockCount,
  });

  final List<ConversationMessage> messages;
  final int? rawLineCount;
  final int? filteredLineCount;
  final int? blockCount;

  @override
  ConsumerState<ConversationReviewScreen> createState() =>
      _ConversationReviewScreenState();
}

class _ConversationReviewScreenState
    extends ConsumerState<ConversationReviewScreen> {
  late List<ConversationMessage> _messages;
  late List<TextEditingController> _textControllers;
  bool _isSubmitting = false;
  bool _showDebugInfo = false;

  @override
  void initState() {
    super.initState();
    _messages = widget.messages
        .map(
          (m) => ConversationMessage(
            role: m.role,
            text: m.text,
            timestamp: m.timestamp,
          ),
        )
        .toList();
    _textControllers = _messages
        .map((m) => TextEditingController(text: m.text))
        .toList();
  }

  @override
  void dispose() {
    for (final controller in _textControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleSpeaker(int index) {
    final current = _messages[index];
    final nextRole = current.role == ConversationRole.partyA
        ? ConversationRole.partyB
        : ConversationRole.partyA;

    setState(() {
      _messages[index] = ConversationMessage(
        role: nextRole,
        text: current.text,
        timestamp: current.timestamp,
      );
    });
  }

  void _updateText(int index, String text) {
    final current = _messages[index];
    _messages[index] = ConversationMessage(
      role: current.role,
      text: text,
      timestamp: current.timestamp,
    );
  }

  void _deleteMessage(int index) {
    setState(() {
      _textControllers[index].dispose();
      _textControllers.removeAt(index);
      _messages.removeAt(index);
    });
  }

  List<ConversationMessage> _buildUpdatedMessages() {
    final updated = <ConversationMessage>[];

    for (var i = 0; i < _messages.length; i++) {
      final base = _messages[i];
      final text = _textControllers[i].text.trim();
      updated.add(
        ConversationMessage(
          role: base.role,
          text: text,
          timestamp: base.timestamp,
        ),
      );
    }

    return updated;
  }

  Future<void> _proceedToAnalysis() async {
    if (_isSubmitting) return;

    final updatedMessages = _buildUpdatedMessages();
    if (updatedMessages.isEmpty ||
        updatedMessages.every((message) => message.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('분석할 대화 내용이 없습니다.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    // Show loading UI immediately while the use case executes.
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AnalyzingScreen()));

    try {
      final useCase = ref.read(analyzeConversationUseCaseProvider);
      final verdict = await useCase.execute(updatedMessages);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              VerdictScreen(verdict: verdict, finalMessages: updatedMessages),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('분석 중 오류 발생: $error')));
      setState(() {
        _isSubmitting = false;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Statistics
    final totalCount = _messages.length;
    final countA = _messages.where((m) => m.role == ConversationRole.partyA).length;
    final countB = _messages.where((m) => m.role == ConversationRole.partyB).length;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text(AppStringsKo.reviewAppBarTitle),
        actions: [
          if (kDebugMode)
            IconButton(
              onPressed: () => setState(() {
                _showDebugInfo = !_showDebugInfo;
              }),
              tooltip: 'OCR Debug Info',
              icon: Icon(
                _showDebugInfo ? Icons.bug_report : Icons.bug_report_outlined,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 1. Summary Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.format_list_bulleted, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '총 $totalCount개 (A: $countA / B: $countB)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  AppStringsKo.reviewGuide,
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),

          // 2. Message List
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Text(
                      '검토할 메시지가 없습니다.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isPartyA = message.role == ConversationRole.partyA;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Role Toggle Pill
                            InkWell(
                              onTap: () => _toggleSpeaker(index),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isPartyA
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.tertiary,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  isPartyA ? 'A' : 'B',
                                  style: TextStyle(
                                    color: isPartyA
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onTertiary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            
                            // Editable Content
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.02),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _textControllers[index],
                                        onChanged: (value) => _updateText(index, value),
                                        minLines: 1,
                                        maxLines: null,
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                                        ),
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _deleteMessage(index),
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          
          if (kDebugMode && _showDebugInfo)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 220),
              padding: const EdgeInsets.all(12),
              color: theme.colorScheme.surfaceContainerHighest,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OCR Pipeline Inspector',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (widget.rawLineCount != null) ...[
                      Text(
                        'Raw lines: ${widget.rawLineCount} → '
                        'Filtered: ${widget.filteredLineCount} → '
                        'Blocks: ${widget.blockCount} → '
                        'Messages: ${_messages.length}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    for (var i = 0; i < _messages.length && i < 15; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '[${_messages[i].role.label}] '
                          '${_messages[i].text.length > 50 ? '${_messages[i].text.substring(0, 50)}...' : _messages[i].text}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (_messages.length > 15)
                      Text(
                        '... and ${_messages.length - 15} more',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: _isSubmitting ? null : _proceedToAnalysis,
                  icon: _isSubmitting 
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.gavel_rounded),
                  label: Text(
                    _isSubmitting
                        ? AppStringsKo.analyzingTitle
                        : AppStringsKo.reviewButtonAnalyze,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
