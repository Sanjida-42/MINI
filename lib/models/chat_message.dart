class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final String? imageUrl;
  final bool isRead;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    this.imageUrl,
    this.isRead = false,
    this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id']?.toString() ?? '',
        senderId: m['sender_id']?.toString() ?? '',
        receiverId: m['receiver_id']?.toString() ?? '',
        content: m['content'] as String? ?? '',
        imageUrl: m['image_url'] as String?,
        isRead: m['is_read'] as bool? ?? false,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;
}
