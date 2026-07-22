import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import '../models/app_notification.dart';

/// In-app (Supabase-backed) notification feed — distinct from the local
/// push NotificationService used for health reminders.
class NotificationFeedService {
  static final _client = SupabaseService.client;

  /// Insert a notification for [userId]. Never throws to the caller —
  /// a failed notification must not break the underlying action.
  static Future<void> create({
    required String userId,
    required String type,
    required String title,
    String? body,
    String? actorId,
    String? actorName,
    String? refId,
  }) async {
    if (userId.isEmpty) return;
    if (actorId != null && actorId == userId) return; // don't notify yourself
    try {
      await _client.from('app_notifications').insert({
        'user_id': userId,
        'type': type,
        'title': title,
        'body': body,
        'actor_id': actorId,
        'actor_name': actorName,
        'ref_id': refId,
      });
    } catch (_) {
      // Swallow — notifications are best-effort.
    }
  }

  static Future<List<AppNotification>> getNotifications(String userId) async {
    final res = await _client
        .from('app_notifications')
        .select('*')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(res)
        .map(AppNotification.fromMap)
        .toList();
  }

  static Future<int> unreadCount(String userId) async {
    final res = await _client
        .from('app_notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return (res as List).length;
  }

  static Future<void> markRead(String id) async {
    await _client.from('app_notifications').update({'is_read': true}).eq('id', id);
  }

  static Future<void> markAllRead(String userId) async {
    await _client
        .from('app_notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  /// Realtime: fires [onChange] whenever this user's notifications change.
  static RealtimeChannel subscribe(String userId, void Function() onChange) {
    return _client
        .channel('app_notifications:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'app_notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe();
  }
}
