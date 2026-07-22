import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_feed_service.dart';
import '../models/app_notification.dart';
import '../widgets/shared/empty_state.dart';
import 'chat/chat_screens.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  RealtimeChannel? _sub;

  @override
  void initState() {
    super.initState();
    _load();
    final uid = _uid;
    if (uid != null) {
      _sub = NotificationFeedService.subscribe(uid, _load);
    }
  }

  @override
  void dispose() {
    _sub?.unsubscribe();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final items = await NotificationFeedService.getNotifications(uid);
      if (mounted) {
        setState(() {
          _items = items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    final uid = _uid;
    if (uid == null) return;
    await NotificationFeedService.markAllRead(uid);
    _load();
  }

  Future<void> _onTap(AppNotification n) async {
    if (!n.isRead) {
      await NotificationFeedService.markRead(n.id);
    }
    if (!mounted) return;
    if (n.type == 'message' && n.refId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            otherUserId: n.refId!,
            otherName: n.actorName ?? 'User',
          ),
        ),
      ).then((_) => _load());
    } else {
      // comment / like → open the forum
      Navigator.pushNamed(context, '/forum').then((_) => _load());
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'message':
        return Icons.chat_bubble_outline;
      case 'comment':
        return Icons.mode_comment_outlined;
      case 'like':
        return Icons.favorite_outline;
      case 'mention':
        return Icons.alternate_email;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'message':
        return Colors.teal;
      case 'comment':
        return Colors.blue;
      case 'like':
        return Colors.red;
      case 'mention':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasUnread = _items.any((n) => !n.isRead);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read',
                  style: TextStyle(color: Colors.teal, fontSize: 13)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _items.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none,
                  title: 'No notifications yet',
                  subtitle: 'Likes, comments, and messages will show up here')
              : RefreshIndicator(
                  onRefresh: _load,
                  color: Colors.teal,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: theme.dividerColor, height: 1),
                    itemBuilder: (context, index) {
                      final n = _items[index];
                      final color = _colorFor(n.type);
                      return Container(
                        color: n.isRead
                            ? null
                            : Colors.teal.withAlpha(isDark ? 30 : 15),
                        child: ListTile(
                          onTap: () => _onTap(n),
                          leading: CircleAvatar(
                            backgroundColor: color.withAlpha(isDark ? 51 : 26),
                            child: Icon(_iconFor(n.type), color: color),
                          ),
                          title: Text(n.title,
                              style: TextStyle(
                                  fontWeight: n.isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                  color: theme.textTheme.titleLarge?.color)),
                          subtitle: n.body != null && n.body!.isNotEmpty
                              ? Text(n.body!,
                                  maxLines: 1, overflow: TextOverflow.ellipsis)
                              : null,
                          trailing: Text(_timeAgo(n.createdAt),
                              style: TextStyle(
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[500],
                                  fontSize: 12)),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
