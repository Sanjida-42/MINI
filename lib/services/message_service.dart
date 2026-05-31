import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class MessageService {
  static final _client = SupabaseService.client;

  /// Get conversations for a user (unique senders/receivers)
  static Future<List<Map<String, dynamic>>> getConversations(
    String userId,
  ) async {
    try {
      print('MessageService: Fetching conversations for $userId...');
      // Get unique conversation partners
      final response = await _client
          .from('messages')
          .select('sender_id, receiver_id')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .order('created_at', ascending: false);

      // Process to get unique conversations
      final Map<String, Map<String, dynamic>> uniqueConvos = {};
      for (final msg in response) {
        final otherId = msg['sender_id'] == userId
            ? msg['receiver_id']
            : msg['sender_id'];
        if (!uniqueConvos.containsKey(otherId)) {
          uniqueConvos[otherId] = msg;
        }
      }

      return uniqueConvos.values.toList();
    } catch (e) {
      throw Exception('Failed to fetch conversations: $e');
    }
  }

  /// Get messages between two users
  static Future<List<Map<String, dynamic>>> getMessages({
    required String userId,
    required String otherUserId,
  }) async {
    try {
      print(
        'MessageService: Fetching messages between $userId and $otherUserId...',
      );
      final response = await _client
          .from('messages')
          .select('*')
          .or(
            'and(sender_id.eq.$userId,receiver_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,receiver_id.eq.$userId)',
          )
          .order('created_at', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch messages: $e');
    }
  }

  /// Send a message
  static Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
  }) async {
    try {
      await _client.from('messages').insert({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'content': content,
      });
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  /// Subscribe to real-time messages
  /// Note: For simplicity, we'll use onPostgresChanges without complex OR filters
  /// The app will need to manage subscriptions for bidirectional messages
  static RealtimeChannel subscribeToMessages({
    required String userId,
    required String otherUserId,
    required Function(Map<String, dynamic>) onMessage,
  }) {
    return _client
        .channel('messages:$userId-$otherUserId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            // Filter messages in callback
            final msg = payload.newRecord;
            final isRelevant =
                (msg['sender_id'] == userId &&
                    msg['receiver_id'] == otherUserId) ||
                (msg['sender_id'] == otherUserId &&
                    msg['receiver_id'] == userId);
            if (isRelevant) {
              onMessage(msg);
            }
          },
        )
        .subscribe();
  }
}
