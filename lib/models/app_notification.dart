class AppNotification {
  final String id;
  final String userId;
  final String type; // 'message' | 'comment' | 'like'
  final String title;
  final String? body;
  final String? actorId;
  final String? actorName;
  final String? refId;
  final bool isRead;
  final DateTime? createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    this.body,
    this.actorId,
    this.actorName,
    this.refId,
    this.isRead = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id']?.toString() ?? '',
        userId: m['user_id']?.toString() ?? '',
        type: m['type'] as String? ?? 'message',
        title: m['title'] as String? ?? '',
        body: m['body'] as String?,
        actorId: m['actor_id'] as String?,
        actorName: m['actor_name'] as String?,
        refId: m['ref_id'] as String?,
        isRead: m['is_read'] as bool? ?? false,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );
}
