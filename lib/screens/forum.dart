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
  String? _selectedTag;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  List<String> _tagsOf(Map<String, dynamic> post) {
    final raw = post['tags'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  List<String> get _allTags {
    final set = <String>{};
    for (final p in _posts) {
      set.addAll(_tagsOf(p));
    }
    return set.toList()..sort();
  }

  List<Map<String, dynamic>> get _filteredPosts => _selectedTag == null
      ? _posts
      : _posts.where((p) => _tagsOf(p).contains(_selectedTag)).toList();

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

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.teal));
    }
    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.forum_outlined,
                size: 64, color: isDark ? Colors.grey[700] : Colors.grey[400]),
            const SizedBox(height: 16),
            Text('No posts yet',
                style: TextStyle(
                    fontSize: 18, color: theme.textTheme.bodyLarge?.color)),
            const SizedBox(height: 8),
            Text('Be the first to share!',
                style: TextStyle(color: theme.textTheme.bodySmall?.color)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/add_post'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal, foregroundColor: Colors.white),
              child: const Text('Create Post'),
            ),
          ],
        ),
      );
    }

    final tags = _allTags;
    final posts = _filteredPosts;

    return Column(
      children: [
        if (tags.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: [
                _tagChip('All', null),
                ...tags.map((t) => _tagChip('#$t', t)),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadPosts,
            color: Colors.teal,
            child: posts.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(
                          child: Text('No posts with #$_selectedTag',
                              style: TextStyle(
                                  color: theme.textTheme.bodySmall?.color))),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      final userName = post['users']?['name'] ?? 'Anonymous';

                      int commentCount = 0;
                      if (post['comments'] != null) {
                        final commentsData = post['comments'];
                        if (commentsData is List && commentsData.isNotEmpty) {
                          commentCount = commentsData[0]['count'] as int;
                        } else if (commentsData is Map) {
                          commentCount = commentsData['count'] as int;
                        }
                      }

                      return PostCard(
                        postId: post['id'],
                        authorId: post['user_id'] ?? '',
                        userName: userName,
                        timeAgo: _formatTimeAgo(post['created_at']),
                        content: post['content'] ?? '',
                        likes: post['likes'] ?? 0,
                        comments: commentCount,
                        currentUserId: _currentUserId,
                        onRefresh: _loadPosts,
                        imageUrl: post['image_url'] as String?,
                        tags: _tagsOf(post),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tagChip(String label, String? value) {
    final selected = _selectedTag == value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: Colors.teal,
        labelStyle: TextStyle(
            color: selected ? Colors.white : null,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal),
        onSelected: (_) => setState(() => _selectedTag = value),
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
