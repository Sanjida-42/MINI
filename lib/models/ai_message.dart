enum AiRole { user, assistant }

class AiMessage {
  final AiRole role;
  final String text;
  final DateTime at;
  final bool isError;

  AiMessage({
    required this.role,
    required this.text,
    DateTime? at,
    this.isError = false,
  }) : at = at ?? DateTime.now();

  bool get isUser => role == AiRole.user;
}
