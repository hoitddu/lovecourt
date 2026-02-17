/// Predefined "Mongyi Law" articles used by the conflict engine.
///
/// These are the ONLY articles the engine may reference.
/// The LLM is strictly prohibited from creating new articles.
///
/// MVP v1 defines 6 core articles aligned to PRD meanings:
/// - Articles 1–5 are triggered by signal matching.
/// - Article 6 (Relationship Preservation Priority) is ALWAYS included
///   in every verdict as a closing principle — it is never "triggered".
///
/// Naming convention: Article [number] — [playful courtroom title]
enum MongyiLaw {
  /// Triggered by: withdrawal, silence, short responses, ignored messages.
  /// Meaning: One party is not responding thoughtfully or at all.
  article1(
    id: 'ART-001',
    title: 'The Response Consideration Act',
    description: 'A response was needed but not given, or given dismissively.',
    mediationHint: 'Every message sent is a hand reaching out. '
        'Even a brief acknowledgment can keep the bridge standing.',
    isMvpCore: true,
  ),

  /// Triggered by: assumption, mind-reading, "you think...", "you feel...".
  /// Meaning: Assumptions are made about the other's emotions without confirming.
  article2(
    id: 'ART-002',
    title: 'The Emotional Confirmation Duty',
    description: 'Assumptions were made about the other\'s feelings '
        'without asking or confirming.',
    mediationHint: 'Assuming what someone feels skips the most important step: '
        'asking. Try "How are you feeling?" before "I know you feel...".',
    isMvpCore: true,
  ),

  /// Triggered by: past_reference, history_dredging, "remember when", "last time".
  /// Meaning: Resolved or old grievances are brought into the current conflict.
  article3(
    id: 'ART-003',
    title: 'The Past Closure Decree',
    description: 'Past grievances were brought into the current discussion.',
    mediationHint: 'Old wounds reopened need new healing. '
        'Focus on what matters right now — the past has its own court date.',
    isMvpCore: true,
  ),

  /// Triggered by: escalation, raised_voice, aggressive_tone, exclamation patterns.
  /// Meaning: Emotional intensity rises sharply in tone or language.
  article4(
    id: 'ART-004',
    title: 'The Expression Temperature Ordinance',
    description: 'Emotional intensity escalated sharply in tone or language.',
    mediationHint: 'Rising voices often mean rising vulnerability. '
        'Lowering the temperature can open the ears and the heart.',
    isMvpCore: true,
  ),

  /// Triggered by: deflection, unspoken_expectation, sarcasm, "you should know".
  /// Meaning: One party expects the other to understand without explicit communication.
  article5(
    id: 'ART-005',
    title: 'The Mind-Reading Prohibition',
    description: 'Unspoken expectations were held, or feelings were '
        'deflected instead of expressed directly.',
    mediationHint: 'No one can read minds — not even in love. '
        'Saying what you need is not weakness, it\'s clarity.',
    isMvpCore: true,
  ),

  /// ALWAYS included as closing principle. Never triggered by signals.
  /// Meaning: The relationship itself has value and must be protected.
  article6(
    id: 'ART-006',
    title: 'The Relationship Preservation Priority',
    description: 'Above all, the relationship itself deserves protection.',
    mediationHint: 'Love is not about winning arguments — '
        'it\'s about choosing each other, even when it\'s hard.',
    isMvpCore: true,
  );

  const MongyiLaw({
    required this.id,
    required this.title,
    required this.description,
    required this.mediationHint,
    required this.isMvpCore,
  });

  final String id;
  final String title;
  final String description;
  final String mediationHint;

  /// Whether this article is part of the MVP v1 core set.
  final bool isMvpCore;

  /// Articles that can be triggered by signal matching (1–5).
  /// Article 6 is excluded because it is always appended, never triggered.
  static List<MongyiLaw> get triggerableArticles =>
      values.where((a) => a != article6).toList();

  /// The closing article that is always included in every verdict.
  static MongyiLaw get closingArticle => article6;
}
