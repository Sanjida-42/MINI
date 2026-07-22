import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Tracks which users are currently online using Supabase Realtime Presence.
/// No database table required — presence state is ephemeral.
class PresenceService {
  static final _client = SupabaseService.client;
  static RealtimeChannel? _channel;
  static final Set<String> _online = {};
  static final List<VoidCallback> _listeners = [];

  static Set<String> get onlineUserIds => _online;
  static bool isOnline(String userId) => _online.contains(userId);

  static void addListener(VoidCallback l) => _listeners.add(l);
  static void removeListener(VoidCallback l) => _listeners.remove(l);

  static void _notify() {
    for (final l in List<VoidCallback>.from(_listeners)) {
      l();
    }
  }

  /// Join the global presence channel and announce [userId] as online.
  static Future<void> start(String userId) async {
    if (_channel != null || userId.isEmpty) return;

    final channel = _client.channel('online-users');
    channel.onPresenceSync((_) {
      _online.clear();
      for (final state in channel.presenceState()) {
        for (final presence in state.presences) {
          final uid = presence.payload['user_id'];
          if (uid is String && uid.isNotEmpty) _online.add(uid);
        }
      }
      _notify();
    }).subscribe((status, _) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await channel.track({
          'user_id': userId,
          'online_at': DateTime.now().toIso8601String(),
        });
      }
    });

    _channel = channel;
  }

  static Future<void> stop() async {
    final channel = _channel;
    _channel = null;
    _online.clear();
    if (channel != null) {
      await channel.untrack();
      await channel.unsubscribe();
    }
    _notify();
  }
}
