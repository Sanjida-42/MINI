import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/widgets.dart';
import '../services/post_service.dart';

class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  Key _feedKey = UniqueKey();

  void _refreshFeed() {
    setState(() {
      _feedKey = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Community Forum',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () async {
              final result = await Navigator.pushNamed(context, '/add_post');
              if (result == true) {
                _refreshFeed();
              }
            },
            icon: const Icon(Icons.add_circle_outline, color: Colors.teal),
          ),
        ],
      ),
      body: PostFeed(key: _feedKey),
    );
  }
}

class PostFeed extends StatefulWidget {
  const PostFeed({super.key});

  @override
  State<PostFeed> createState() => _PostFeedState();
}

class _PostFeedState extends State<PostFeed> {
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    try {
      final posts = await PostService.getPosts();
      if (mounted) {
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading posts: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return _isLoading
        ? const Center(child: CircularProgressIndicator(color: Colors.teal))
        : _posts.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 64,
                  color: isDark ? Colors.grey[700] : Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No posts yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Be the first to share!',
                  style: TextStyle(color: theme.textTheme.bodySmall?.color),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/add_post');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Create Post'),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _loadPosts,
            color: Colors.teal,
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _posts.length,
              itemBuilder: (context, index) {
                final post = _posts[index];
                final userName = post['users']?['name'] ?? 'Anonymous';

                // Parse comment count
                // Supabase returns [{count: 3}] for 'comments'
                int commentCount = 0;
                if (post['comments'] != null) {
                  final commentsData = post['comments'];
                  if (commentsData is List && commentsData.isNotEmpty) {
                    commentCount = commentsData[0]['count'] as int;
                  } else if (commentsData is Map) {
                    // Handle single object case if structure differs
                    commentCount = commentsData['count'] as int;
                  }
                }

                return PostCard(
                  postId: post['id'],
                  authorId: post['user_id'] ?? '', // Pass authorId
                  userName: userName,
                  timeAgo: _formatTimeAgo(post['created_at']),
                  content: post['content'] ?? '',
                  likes: post['likes'] ?? 0,
                  comments: commentCount,
                  currentUserId: _currentUserId,
                  onRefresh: _loadPosts,
                );
              },
            ),
          );
  }

  String _formatTimeAgo(String? dateString) {
    if (dateString == null) return 'Just now';

    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}m ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return 'Recently';
    }
  }
}
