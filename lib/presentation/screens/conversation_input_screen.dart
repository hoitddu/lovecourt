import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/conversation_role.dart';
import 'package:love_court/data/models/conversation_message.dart';
import 'package:love_court/data/models/ocr_result.dart';
import 'package:love_court/domain/parsers/kakao_ocr_post_processor.dart';
import 'package:love_court/domain/parsers/kakao_text_parser.dart';
import 'package:love_court/presentation/providers/conversation_providers.dart';
import 'package:love_court/presentation/providers/service_providers.dart';
import 'package:love_court/presentation/screens/conversation_review_screen.dart';
import 'package:love_court/presentation/utils/web_image_picker.dart';
import 'package:love_court/presentation/widgets/message_bubble.dart';

class ConversationInputScreen extends ConsumerStatefulWidget {
  const ConversationInputScreen({super.key});

  @override
  ConsumerState<ConversationInputScreen> createState() =>
      _ConversationInputScreenState();
}

class _ConversationInputScreenState
    extends ConsumerState<ConversationInputScreen> {
  final _controller = TextEditingController();
  final _pasteController = TextEditingController();
  final _scrollController = ScrollController();
  final _kakaoParser = const KakaoTextParser();
  final _ocrPostProcessor = const KakaoOcrPostProcessor();
  final _imagePicker = ImagePicker();
  bool _isOcrProcessing = false;

  // 0: Paste, 1: OCR
  int _inputModeIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    _pasteController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final role = ref.read(activeRoleProvider);
    ref.read(conversationMessagesProvider.notifier).addMessage(role, text);
    _controller.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitToJudge() {
    final messages = ref.read(conversationMessagesProvider);
    if (messages.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationReviewScreen(messages: messages),
      ),
    );
  }

  void _parseAndReview() {
    final parsedMessages = _kakaoParser.parse(_pasteController.text);
    if (parsedMessages.isEmpty) {
      _showSnackBar('대화 내용을 찾지 못했어요. 텍스트를 확인해주세요.');
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationReviewScreen(messages: parsedMessages),
      ),
    );
  }

  Future<void> _uploadScreenshotAndParse() async {
    if (_isOcrProcessing) return;
    setState(() {
      _isOcrProcessing = true;
    });

    try {
      final pickedFiles = await _pickImages();
      if (!mounted) return;

      if (pickedFiles.isEmpty) {
        // User cancelled picker
        return;
      }

      final ocrService = ref.read(ocrServiceProvider);
      final allMessages = <ConversationMessage>[];
      int totalRaw = 0;
      int totalFiltered = 0;
      int totalBlocks = 0;

      if (kIsWeb) {
        // Web OCR Logic
        for (final file in pickedFiles) {
          try {
            final bytes = await file.readAsBytes();
            final result =
                await ocrService.extractStructuredFromImageBytes(bytes);

            if (result.hasStructuredData) {
              final postResult = _ocrPostProcessor.postProcessOcr(
                lines: result.lines,
                imageWidth: result.width,
                imageHeight: result.height,
              );
              allMessages.addAll(postResult.messages);
              totalRaw += postResult.rawLineCount;
              totalFiltered += postResult.filteredLineCount;
              totalBlocks += postResult.blockCount;
            } else if (result.text.trim().isNotEmpty) {
              allMessages.addAll(_kakaoParser.parse(result.text));
            }
          } catch (_) {}
        }
      } else {
        // Mobile OCR Logic
        final ocrLines = <String>[];
        for (final file in pickedFiles) {
          try {
            final imageSource = await _buildOcrImageSource(file);
            final text =
                await ocrService.extractTextFromImagePath(imageSource);
            if (text.trim().isNotEmpty) {
              ocrLines.add(text.trim());
            }
          } catch (_) {}
        }
        if (ocrLines.isNotEmpty) {
          final ocrText = ocrLines.join('\n');
          allMessages.addAll(_kakaoParser.parse(ocrText));
        }
      }

      if (!mounted) return;

      if (allMessages.isEmpty) {
        _showSnackBar('이미지에서 대화를 읽지 못했어요. 더 선명한 이미지를 시도해보세요.');
        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConversationReviewScreen(
            messages: allMessages,
            rawLineCount: totalRaw > 0 ? totalRaw : null,
            filteredLineCount: totalFiltered > 0 ? totalFiltered : null,
            blockCount: totalBlocks > 0 ? totalBlocks : null,
          ),
        ),
      );
    } catch (_) {
      _showSnackBar(AppStringsKo.errorGeneric);
    } finally {
      if (mounted) {
        setState(() {
          _isOcrProcessing = false;
        });
      }
    }
  }

  Future<List<XFile>> _pickImages() async {
    if (kIsWeb) {
      return pickWebImages();
    }
    try {
      final multi = await _imagePicker.pickMultiImage();
      if (multi.isNotEmpty) return multi;
    } catch (_) {}
    
    // Fallback to single picker if multi fails (some older androids)
    final single = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (single == null) return const <XFile>[];
    return <XFile>[single];
  }

  Future<String> _buildOcrImageSource(XFile file) async {
    if (!kIsWeb) return file.path;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw UnsupportedError('Empty image');
    final mimeType = file.mimeType?.trim() ?? 'image/png';
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final messages = ref.watch(conversationMessagesProvider);
    final activeRole = ref.watch(activeRoleProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text(AppStringsKo.inputAppBarTitle),
        actions: [
          if (messages.isNotEmpty)
            TextButton.icon(
              onPressed: _submitToJudge,
              icon: const Icon(Icons.gavel),
              label: const Text('제출'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onPrimary,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Mode Switch
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('텍스트 붙여넣기'),
                  icon: Icon(Icons.paste_rounded),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('이미지 (OCR)'),
                  icon: Icon(Icons.image_search_rounded),
                ),
              ],
              selected: {_inputModeIndex},
              onSelectionChanged: (Set<int> newSelection) {
                setState(() {
                  _inputModeIndex = newSelection.first;
                });
              },
              style: ButtonStyle(
                visualDensity: VisualDensity.comfortable,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: MaterialStateProperty.all(
                  BorderSide(color: theme.colorScheme.primary),
                ),
              ),
            ),
          ),

          Expanded(
            child: IndexedStack(
              index: _inputModeIndex,
              children: [
                // 1. Text Paste Mode
                _buildPasteMode(theme),
                
                // 2. OCR Mode
                _buildOcrMode(theme),
              ],
            ),
          ),
          
          // Manual Chat Entry (Bottom Sheet style or persistent)
          // For now, keeping it simple as an expansion or just bottom area
          // Let's keep the manual entry area always visible at bottom ONLY if 
          // we are in a mode that supports it? Or just make it a separate thing?
          // Current design had it at the bottom.
          
          if (messages.isNotEmpty) ...[
             const Divider(height: 1),
             Container(
                height: 200, // Preview of manually added messages
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text('수동 입력된 대화 (${messages.length}건)', style: theme.textTheme.labelSmall),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: messages.length,
                        itemBuilder: (context, index) => MessageBubble(message: messages[index]),
                      ),
                    ),
                  ],
                ),
             ),
          ],
          
          // Manual input field (always available for editing/adding)
          _buildManualInputArea(theme, activeRole),
        ],
      ),
    );
  }

  Widget _buildPasteMode(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStringsKo.inputSectionPaste,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pasteController,
                    minLines: 8,
                    maxLines: 15,
                    decoration: InputDecoration(
                      hintText: AppStringsKo.inputPasteHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _parseAndReview,
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: const Text(AppStringsKo.inputButtonParse),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildTipCard(theme, '💡 팁: 날짜와 시간까지 포함해서 전체를 복사하면 분석이 더 정확해요!'),
        ],
      ),
    );
  }

  Widget _buildOcrMode(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 64,
                    color: theme.colorScheme.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '카톡 캡처 이미지를 업로드하세요.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '여러 장을 한 번에 선택할 수 있어요.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _isOcrProcessing ? null : _uploadScreenshotAndParse,
                    icon: _isOcrProcessing
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.upload_file_rounded),
                    label: Text(
                      _isOcrProcessing
                          ? '분석 중...'
                          : (kIsWeb ? AppStringsKo.inputButtonOcrWeb : AppStringsKo.inputButtonOcrMobile),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (kIsWeb) ...[
            const SizedBox(height: 16),
            _buildTipCard(theme, AppStringsKo.inputOcrWebNote),
          ],
        ],
      ),
    );
  }

  Widget _buildTipCard(ThemeData theme, String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.secondary.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline_rounded, size: 20, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualInputArea(ThemeData theme, ConversationRole activeRole) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Role Toggle
          Row(
            children: [
              Text('대화 수동 추가', style: theme.textTheme.labelSmall),
              const Spacer(),
              SegmentedButton<ConversationRole>(
                segments: const [
                  ButtonSegment(value: ConversationRole.partyA, label: Text('나 (A)')),
                  ButtonSegment(value: ConversationRole.partyB, label: Text('상대 (B)')),
                ],
                selected: {activeRole},
                onSelectionChanged: (selected) {
                  ref.read(activeRoleProvider.notifier).state = selected.first;
                },
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: activeRole == ConversationRole.partyA
                        ? '나의 메시지 입력...'
                        : '상대방의 메시지 입력...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                  ),
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sendMessage,
                icon: const Icon(Icons.arrow_upward_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
