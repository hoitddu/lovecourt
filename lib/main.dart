import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/theme/app_theme.dart';
import 'package:love_court/presentation/screens/home_screen.dart';

void main() {
  runApp(const ProviderScope(child: LoveCourtApp()));
}

/// Root widget for the LOVE Court application.
///
/// Architecture overview:
/// ┌──────────────────────────────────────────────────┐
/// │                   UI Layer                        │
/// │  HomeScreen → ConversationInput → Analyzing       │
/// │  → VerdictScreen → SummaryScreen                  │
/// ├──────────────────────────────────────────────────┤
/// │               Provider Layer (Riverpod)           │
/// │  conversationMessagesProvider                     │
/// │  verdictProvider → AnalyzeConversationUseCase     │
/// ├──────────────────────────────────────────────────┤
/// │               Domain Layer                        │
/// │  AnalyzeConversationUseCase (orchestrator)        │
/// ├──────────────────────────────────────────────────┤
/// │               Service Layer                       │
/// │  ┌─────────┐  ┌──────────────┐  ┌─────────────┐ │
/// │  │PreParser │→ │ConflictEngine│→ │   Judge     │ │
/// │  │  (LLM)  │  │  (Rules)     │  │   (LLM)     │ │
/// │  └─────────┘  └──────────────┘  └─────────────┘ │
/// └──────────────────────────────────────────────────┘
class LoveCourtApp extends StatelessWidget {
  const LoveCourtApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LOVE Court',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
