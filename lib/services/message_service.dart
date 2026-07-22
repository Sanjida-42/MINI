import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import 'user_service.dart';
import 'storage_service.dart';
import 'notification_feed_service.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';

class MessageService {
  static final _client = SupabaseService.client;

  /// Build the conversation list for [userId]: one entry per chat partner,
  /// with the partner's name, last message, time, and unread count.
  static Future<List<Conversation>> getConversations(String userId) async {
    final res = await _client
        .from('messages')
        .select('*')
        .or('sender_id.eq.$userId,receiver_id.eq.$userId')
        .order('created_at', ascending: false);

    final rows = List<Map<String, dynamic>>.from(res);

    // Group messages by the other participant (rows are newest-first).
    final byPartner = <String, List<ChatMessage>>{};
    for (final r in rows) {
      final m = ChatMessage.fromMap(r);
      final partner = m.senderId == userId ? m.receiverId : m.senderId;
      if (partner.isEmpty) continue;
      (byPartner[partner] ??= []).add(m);
    }
    if (byPartner.isEmpty) return [];

    // Resolve partner names in one query.
    final names = <String, String>{};
    try {
      final users = await _client
          .from('users')
          .select('id,name')
          .inFilter('id', byPartner.keys.toList());
      for (final u in (users as List)) {
        names[u['id'].toString()] = (u['name'] as String?) ?? 'User';
      }
    } catch (_) {
      // Names are best-effort; fall back to 'User'.
    }

    final convos = <Conversation>[];
    byPartner.forEach((partner, msgs) {
      final last = msgs.first; // newest
      final unread = msgs
          .where((m) =>
              m.receiverId == userId && m.senderId == partner && !m.isRead)
          .length;
      convos.add(Conversation(
        otherUserId: partner,
        otherName: names[partner] ?? 'User',
        lastMessage: last.content.isNotEmpty
            ? last.content
            : (last.hasImage ? '📷 Photo' : ''),
        lastAt: last.createdAt,
        unreadCount: unread,
      ));
    });

    convos.sort(
        (a, b) => (b.lastAt ?? DateTime(0)).compareTo(a.lastAt ?? DateTime(0)));
    return convos;
  }

  /// Messages exchanged between [userId] and [otherUserId], oldest-first.
  static Future<List<ChatMessage>> getMessages({
    required String userId,
    required String otherUserId,
  }) async {
    final res = await _client
        .from('messages')
        .select('*')
        .or(
          'and(sender_id.eq.$userId,receiver_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,receiver_id.eq.$userId)',
        )
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(res)
        .map(ChatMessage.fromMap)
        .toList();
  }

  /// Send a message (optionally with an image) and notify the receiver.
  static Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    String content = '',
    String? imageUrl,
  }) async {
    await _client.from('messages').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      if (imageUrl != null) 'image_url': imageUrl,
    });

    // Best-effort notification for the receiver.
    var senderName = 'Someone';
    try {
      final profile = await UserService.getProfile(senderId);
      final name = profile?['name'];
      if (name is String && name.isNotEmpty) senderName = name;
    } catch (_) {}

    final preview = imageUrl != null && content.isEmpty
        ? '📷 Photo'
        : (content.length > 60 ? '${content.substring(0, 60)}…' : content);
    await NotificationFeedService.create(
      userId: receiverId,
      type: 'message',
      title: '$senderName sent you a message',
      body: preview,
      actorId: senderId,
      actorName: senderName,
      refId: senderId,
    );
  }

  /// Upload a chat image to the shared 'pet-images' bucket; returns its URL.
  static Future<String> uploadChatImage(String senderId, File file) async {
    final path =
        'chat/$senderId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    return StorageService.uploadImage(
      bucket: 'pet-images',
      path: path,
      file: file,
    );
  }

  /// Mark all messages from [otherUserId] to [userId] as read.
  static Future<void> markConversationRead({
    required String userId,
    required String otherUserId,
  }) async {
    await _client
        .from('messages')
        .update({'is_read': true})
        .eq('receiver_id', userId)
        .eq('sender_id', otherUserId)
        .eq('is_read', false);
  }

  /// Realtime: new messages inserted in this 1:1 conversation.
  static RealtimeChannel subscribeToMessages({
    required String userId,
    required String otherUserId,
    required void Function(ChatMessage) onMessage,
  }) {
    return _client
        .channel('messages:$userId-$otherUserId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final msg = ChatMessage.fromMap(payload.newRecord);
            final relevant = (msg.senderId == userId &&
                    msg.receiverId == otherUserId) ||
                (msg.senderId == otherUserId && msg.receiverId == userId);
            if (relevant) onMessage(msg);
          },
        )
        .subscribe();
  }

  /// Realtime: any change to messages involving [userId] (for the list).
  static RealtimeChannel subscribeToConversationList({
    required String userId,
    required void Function() onChange,
  }) {
    return _client
        .channel('conv-list:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final rec =
                payload.newRecord.isNotEmpty ? payload.newRecord : payload.oldRecord;
            if (rec['sender_id'] == userId || rec['receiver_id'] == userId) {
              onChange();
            }
          },
        )
        .subscribe();
  }
}
