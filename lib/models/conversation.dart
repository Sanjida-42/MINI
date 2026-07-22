class Conversation {
  final String otherUserId;
  final String otherName;
  final String lastMessage;
  final DateTime? lastAt;
  final int unreadCount;

  Conversation({
    required this.otherUserId,
    required this.otherName,
    required this.lastMessage,
    this.lastAt,
    this.unreadCount = 0,
  });
}
