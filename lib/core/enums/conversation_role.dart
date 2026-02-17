/// Identifies which party in the conversation is speaking.
///
/// Roles are neutral labels — they carry no implied blame or hierarchy.
/// The courtroom theme uses "Party A" and "Party B" to maintain
/// impartiality throughout the mediation process.
enum ConversationRole {
  partyA(label: 'Party A'),
  partyB(label: 'Party B');

  const ConversationRole({required this.label});

  final String label;
}
