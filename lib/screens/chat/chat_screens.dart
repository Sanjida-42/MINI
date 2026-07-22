import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/message_service.dart';
import '../../services/presence_service.dart';
import '../../models/chat_message.dart';
import '../../models/conversation.dart';

String _timeAgo(DateTime? dt) {
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return '${dt.day}/${dt.month}';
}

/// Chat List Screen - Shows all conversations
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Conversation> _conversations = [];
  bool _isLoading = true;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  RealtimeChannel? _listSub;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    PresenceService.addListener(_onPresence);
    final uid = _currentUserId;
    if (uid != null) {
      _listSub = MessageService.subscribeToConversationList(
        userId: uid,
        onChange: _loadConversations,
      );
    }
  }

  @override
  void dispose() {
    PresenceService.removeListener(_onPresence);
    _listSub?.unsubscribe();
    super.dispose();
  }

  void _onPresence() {
    if (mounted) setState(() {});
  }

  Future<void> _loadConversations() async {
    if (_currentUserId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final convos = await MessageService.getConversations(_currentUserId);
      if (mounted) {
        setState(() {
          _conversations = convos;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading conversations: $e')),
        );
      }
    }
  }

  void _openChat(Conversation c) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          otherUserId: c.otherUserId,
          otherName: c.otherName,
        ),
      ),
    ).then((_) => _loadConversations());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Messages',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline,
                          size: 64,
                          color: isDark ? Colors.grey[700] : Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('No messages yet',
                          style: TextStyle(
                              fontSize: 18,
                              color: theme.textTheme.bodyLarge?.color)),
                      const SizedBox(height: 8),
                      Text('Start a conversation from an adoption listing!',
                          style:
                              TextStyle(color: theme.textTheme.bodySmall?.color)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadConversations,
                  color: Colors.teal,
                  child: ListView.separated(
                    itemCount: _conversations.length,
                    separatorBuilder: (context, index) => Divider(
                        color: theme.dividerColor, height: 1, indent: 70),
                    itemBuilder: (context, index) {
                      final c = _conversations[index];
                      final online = PresenceService.isOnline(c.otherUserId);
                      final initial = c.otherName.isNotEmpty
                          ? c.otherName[0].toUpperCase()
                          : 'U';
                      return ListTile(
                        onTap: () => _openChat(c),
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  Colors.teal.withAlpha(isDark ? 51 : 26),
                              child: Text(initial,
                                  style: const TextStyle(
                                      color: Colors.teal,
                                      fontWeight: FontWeight.bold)),
                            ),
                            if (online)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: theme.scaffoldBackgroundColor,
                                        width: 2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(c.otherName,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.titleLarge?.color)),
                        subtitle: Text(
                          c.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              TextStyle(color: theme.textTheme.bodySmall?.color),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(_timeAgo(c.lastAt),
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[500],
                                    fontSize: 12)),
                            const SizedBox(height: 4),
                            if (c.unreadCount > 0)
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                    color: Colors.teal, shape: BoxShape.circle),
                                constraints: const BoxConstraints(
                                    minWidth: 22, minHeight: 22),
                                child: Text('${c.unreadCount}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

/// Chat Detail Screen - Shows messages with a specific user
class ChatDetailScreen extends StatefulWidget {
  final String otherUserId;
  final String otherName;

  const ChatDetailScreen({
    super.key,
    required this.otherUserId,
    required this.otherName,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _sendingImage = false;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  RealtimeChannel? _subscription;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeToMessages();
    PresenceService.addListener(_onPresence);
  }

  void _onPresence() {
    if (mounted) setState(() {});
  }

  Future<void> _loadMessages() async {
    final uid = _currentUserId;
    if (uid == null) {
      setState(() => _isLoading = false);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final messages = await MessageService.getMessages(
        userId: uid,
        otherUserId: widget.otherUserId,
      );
      await MessageService.markConversationRead(
          userId: uid, otherUserId: widget.otherUserId);
      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _subscribeToMessages() {
    final uid = _currentUserId;
    if (uid == null) return;
    _subscription = MessageService.subscribeToMessages(
      userId: uid,
      otherUserId: widget.otherUserId,
      onMessage: (newMessage) {
        if (!mounted) return;
        setState(() => _messages.add(newMessage));
        _scrollToBottom();
        // Incoming message → mark read immediately since the chat is open.
        if (newMessage.senderId == widget.otherUserId) {
          MessageService.markConversationRead(
              userId: uid, otherUserId: widget.otherUserId);
        }
      },
    );
  }

  Future<void> _sendMessage() async {
    final uid = _currentUserId;
    if (_messageController.text.trim().isEmpty || uid == null) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();
    try {
      await MessageService.sendMessage(
        senderId: uid,
        receiverId: widget.otherUserId,
        content: messageText,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error sending message: $e')));
      }
    }
  }

  Future<void> _sendImage() async {
    final uid = _currentUserId;
    if (uid == null || _sendingImage) return;
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
    if (picked == null) return;

    setState(() => _sendingImage = true);
    try {
      final url =
          await MessageService.uploadChatImage(uid, File(picked.path));
      await MessageService.sendMessage(
        senderId: uid,
        receiverId: widget.otherUserId,
        imageUrl: url,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error sending image: $e')));
      }
    } finally {
      if (mounted) setState(() => _sendingImage = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    PresenceService.removeListener(_onPresence);
    _subscription?.unsubscribe();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final online = PresenceService.isOnline(widget.otherUserId);
    final initial =
        widget.otherName.isNotEmpty ? widget.otherName[0].toUpperCase() : 'U';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.teal.withAlpha(isDark ? 51 : 26),
              child: Text(initial,
                  style: const TextStyle(
                      color: Colors.teal, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.otherName,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87)),
                Text(online ? 'Online' : 'Offline',
                    style: TextStyle(
                        fontSize: 12,
                        color: online ? Colors.green : Colors.grey)),
              ],
            ),
          ],
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 1,
        iconTheme: theme.iconTheme,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.teal))
                : _messages.isEmpty
                    ? Center(
                        child: Text('No messages yet. Say hi!',
                            style: TextStyle(
                                color: theme.textTheme.bodySmall?.color)),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          final isMine = message.senderId == _currentUserId;
                          return _buildMessageBubble(message, isMine);
                        },
                      ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? theme.colorScheme.surface : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black26 : Colors.grey.withAlpha(26),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _sendingImage ? null : _sendImage,
                  icon: _sendingImage
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.teal))
                      : const Icon(Icons.image_outlined, color: Colors.teal),
                  tooltip: 'Send photo',
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[600]),
                      filled: true,
                      fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: isDark
                            ? BorderSide.none
                            : BorderSide(color: Colors.grey[300]!),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.teal,
                  child: IconButton(
                    onPressed: _sendMessage,
                    icon:
                        const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isMine) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: isMine ? const Radius.circular(20) : Radius.zero,
      bottomRight: isMine ? Radius.zero : const Radius.circular(20),
    );
    final bubbleColor =
        isMine ? Colors.teal : (isDark ? Colors.grey[800] : Colors.grey[200]);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.7),
        decoration: BoxDecoration(color: bubbleColor, borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasImage)
              GestureDetector(
                onTap: () => _openImage(message.imageUrl!),
                child: Hero(
                  tag: 'chat_img_${message.id}',
                  child: Image.network(
                    message.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Icon(Icons.broken_image, color: Colors.white70),
                    ),
                  ),
                ),
              ),
            if (message.content.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(message.content,
                    style: TextStyle(
                        color: isMine
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black87),
                        fontSize: 15)),
              ),
          ],
        ),
      ),
    );
  }

  void _openImage(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
