import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'user_service.dart';
import 'notification_feed_service.dart';
import '../core/app_log.dart';

class PostService {
  static final _client = SupabaseService.client;

  /// Get all forum posts
  static Future<List<Map<String, dynamic>>> getPosts() async {
    try {
      AppLog.d('PostService: Fetching posts...');
      // Try fetching with all relations first
      // If this fails with "more than one relation", we need to know exactly why
      // For now, we print the raw error
      final response = await _client
          .from('posts')
          .select('*, users!posts_user_id_fkey(name), comments(count)')
          .order('created_at', ascending: false);

      AppLog.d('PostService: Fetched ${response.length} posts');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      AppLog.e('PostService: ERROR fetching posts: $e');
      if (e is PostgrestException) {
        AppLog.e('Postgrest Error Details:');
        AppLog.d('Code: ${e.code}');
        AppLog.d('Message: ${e.message}');
        AppLog.d('Details: ${e.details}');
        AppLog.d('Hint: ${e.hint}');
      }
      rethrow; // Re-throw to show in UI
    }
  }

  static final _mentionRegex = RegExp(r'@([A-Za-z0-9_]{2,})');

  /// Create a new post (optionally with an image and tags)
  static Future<void> createPost({
    required String userId,
    required String content,
    String? imageUrl,
    List<String>? tags,
  }) async {
    AppLog.d('PostService: Creating post...');
    final payload = {
      'user_id': userId,
      'content': content,
      if (imageUrl != null) 'image_url': imageUrl,
      if (tags != null && tags.isNotEmpty) 'tags': tags,
    };
    try {
      await _client.from('posts').insert(payload);
      AppLog.d('PostService: Post created successfully');
      await _notifyMentions(content: content, actorId: userId);
    } on PostgrestException catch (e) {
      AppLog.e('PostService: Postgrest Error during createPost!');
      AppLog.d('Code: ${e.code}');
      AppLog.d('Message: ${e.message}');
      AppLog.d('Details: ${e.details}');
      AppLog.d('Hint: ${e.hint}');

      // Error 23503: Foreign Key Violation (User ID missing in public.users)
      if (e.code == '23503') {
        AppLog.d(
          'PostService: Detected missing user profile (FK error). Attempting auto-fix...',
        );
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null && user.uid == userId) {
            await UserService.ensureProfile(
              userId: user.uid,
              email: user.email ?? 'no-email@example.com',
              name: user.displayName,
            );
            AppLog.d('PostService: Profile fixed. Retrying post creation...');

            // Retry creation
            await _client.from('posts').insert(payload);
            AppLog.d('PostService: Retry successful!');
            await _notifyMentions(content: content, actorId: userId);
            return;
          }
        } catch (repairError) {
          AppLog.e('PostService: Auto-fix failed: $repairError');
        }
      }

      if (e.code == '42501' || e.code == '42205') {
        throw Exception(
          'SECURITY BLOCKED: RLS Policy. Run disable_rls.sql script in Supabase.',
        );
      }
      throw Exception('Database Error: ${e.message} (Code: ${e.code})');
    } catch (e) {
      AppLog.e('PostService: Unknown error during createPost: $e');
      throw Exception('Failed to create post: $e');
    }
  }

  /// Best-effort: notify users named in @mentions within [content].
  /// Matches a user whose name starts with the mention (case-insensitive).
  static Future<void> _notifyMentions({
    required String content,
    required String actorId,
    String? refId,
  }) async {
    try {
      final names =
          _mentionRegex.allMatches(content).map((m) => m.group(1)!).toSet();
      if (names.isEmpty) return;

      var actorName = 'Someone';
      final actorProfile = await UserService.getProfile(actorId);
      final an = actorProfile?['name'];
      if (an is String && an.isNotEmpty) actorName = an;

      for (final name in names) {
        final users = await _client
            .from('users')
            .select('id,name')
            .ilike('name', '$name%')
            .limit(1);
        if ((users as List).isEmpty) continue;
        final mentionedId = users.first['id'] as String?;
        if (mentionedId == null || mentionedId == actorId) continue;
        await NotificationFeedService.create(
          userId: mentionedId,
          type: 'mention',
          title: '$actorName mentioned you',
          body: content.length > 60 ? '${content.substring(0, 60)}…' : content,
          actorId: actorId,
          actorName: actorName,
          refId: refId,
        );
      }
    } catch (_) {
      // best-effort
    }
  }

  /// Posts that contain [tag] (server-side array filter).
  static Future<List<Map<String, dynamic>>> getPostsByTag(String tag) async {
    try {
      final response = await _client
          .from('posts')
          .select('*, users!posts_user_id_fkey(name), comments(count)')
          .contains('tags', [tag]).order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      AppLog.e('PostService: Error fetching posts by tag: $e');
      rethrow;
    }
  }

  /// Get comments for a post
  static Future<List<Map<String, dynamic>>> getComments(String postId) async {
    try {
      AppLog.d('PostService: Fetching comments for $postId...');
      final response = await _client
          .from('comments')
          .select('*, users(name)')
          .eq('post_id', postId)
          .order('created_at', ascending: true);
      AppLog.d('PostService: Fetched ${response.length} comments');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      AppLog.e('PostService: Error fetching comments: $e');
      throw Exception('Failed to fetch comments: $e');
    }
  }

  /// Add a comment to a post
  static Future<void> addComment({
    required String postId,
    required String userId,
    required String content,
  }) async {
    try {
      await _client.from('comments').insert({
        'post_id': postId,
        'user_id': userId,
        'content': content,
      });
      await _notifyPostOwner(
        postId: postId,
        actorId: userId,
        type: 'comment',
        verb: 'commented on',
        body: content,
      );
      await _notifyMentions(
          content: content, actorId: userId, refId: postId);
    } catch (e) {
      AppLog.e('PostService: Error adding comment: $e');
      throw Exception('Failed to add comment: $e');
    }
  }

  /// Best-effort: notify a post's owner of a comment/like. Never throws.
  static Future<void> _notifyPostOwner({
    required String postId,
    required String actorId,
    required String type,
    required String verb,
    String? body,
  }) async {
    try {
      final post = await _client
          .from('posts')
          .select('user_id')
          .eq('id', postId)
          .maybeSingle();
      final ownerId = post?['user_id'] as String?;
      if (ownerId == null || ownerId == actorId) return;

      var actorName = 'Someone';
      final profile = await UserService.getProfile(actorId);
      final name = profile?['name'];
      if (name is String && name.isNotEmpty) actorName = name;

      await NotificationFeedService.create(
        userId: ownerId,
        type: type,
        title: '$actorName $verb your post',
        body: body != null && body.length > 60
            ? '${body.substring(0, 60)}…'
            : body,
        actorId: actorId,
        actorName: actorName,
        refId: postId,
      );
    } catch (_) {
      // best-effort
    }
  }

  /// Delete a comment
  static Future<void> deleteComment({
    required String commentId,
    required String userId,
  }) async {
    try {
      // Security check is handled by RLS, but good to have explicit check conceptually
      // We perform the delete directly. RLS should ensure only owner can delete.
      await _client
          .from('comments')
          .delete()
          .eq('id', commentId)
          .eq('user_id', userId); // Ensure user owns the comment

      // Also decrement comment count in UI?
      // The count on the post is a computed value or related count.
      // Supabase doesn't auto-decrement a 'count' field unless we have a trigger.
      // But for now, we just delete the row.
    } catch (e) {
      AppLog.e('PostService: Error deleting comment: $e');
      throw Exception('Failed to delete comment: $e');
    }
  }

  /// Delete a post
  static Future<void> deletePost({
    required String postId,
    required String userId,
  }) async {
    try {
      await _client
          .from('posts')
          .delete()
          .eq('id', postId)
          .eq('user_id', userId);
      AppLog.d('PostService: Post deleted successfully');
    } catch (e) {
      AppLog.e('PostService: Error deleting post: $e');
      throw Exception('Failed to delete post: $e');
    }
  }

  /// Update a post
  static Future<void> updatePost({
    required String postId,
    required String userId,
    required String newContent,
  }) async {
    try {
      await _client
          .from('posts')
          .update({'content': newContent})
          .eq('id', postId)
          .eq('user_id', userId);
      AppLog.d('PostService: Post updated successfully');
    } catch (e) {
      AppLog.e('PostService: Error updating post: $e');
      throw Exception('Failed to update post: $e');
    }
  }

  /// Update a comment
  static Future<void> updateComment({
    required String commentId,
    required String userId,
    required String newContent,
  }) async {
    try {
      await _client
          .from('comments')
          .update({'content': newContent})
          .eq('id', commentId)
          .eq('user_id', userId);
    } catch (e) {
      AppLog.e('PostService: Error updating comment: $e');
      throw Exception('Failed to update comment: $e');
    }
  }

  /// Toggle like on a post
  static Future<void> toggleLike({
    required String postId,
    required String userId,
  }) async {
    try {
      // Check if already liked
      final existingLike = await _client
          .from('post_likes')
          .select()
          .eq('post_id', postId)
          .eq('user_id', userId)
          .maybeSingle();

      if (existingLike != null) {
        // Unlike
        await _client
            .from('post_likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);

        // Decrement like count
        await _client.rpc('decrement_post_likes', params: {'post_id': postId});
      } else {
        // Like
        await _client.from('post_likes').insert({
          'post_id': postId,
          'user_id': userId,
        });

        // Increment like count
        await _client.rpc('increment_post_likes', params: {'post_id': postId});

        await _notifyPostOwner(
          postId: postId,
          actorId: userId,
          type: 'like',
          verb: 'liked',
        );
      }
    } catch (e) {
      AppLog.e('PostService: Error toggling like: $e');
      throw Exception('Failed to toggle like: $e');
    }
  }

  /// Check if user has liked a post
  static Future<bool> hasUserLiked({
    required String postId,
    required String userId,
  }) async {
    try {
      final response = await _client
          .from('post_likes')
          .select()
          .eq('post_id', postId)
          .eq('user_id', userId)
          .maybeSingle();
      return response != null;
    } catch (e) {
      AppLog.e('PostService: Error checking if liked: $e');
      return false;
    }
  }

  /// Get posts liked by user (for "Saved" screen)
  static Future<List<Map<String, dynamic>>> getLikedPosts(String userId) async {
    try {
      AppLog.d('PostService: Fetching liked posts for ${AppLog.redact(userId)}...');
      final response = await _client
          .from('post_likes')
          .select('posts(*, users!posts_user_id_fkey(name))')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      // Extract posts from the response
      final List<Map<String, dynamic>> posts = [];
      for (var item in response) {
        if (item['posts'] != null) {
          posts.add(item['posts'] as Map<String, dynamic>);
        }
      }
      AppLog.d('PostService: Fetched ${posts.length} liked posts');
      return posts;
    } catch (e) {
      AppLog.e('PostService: Error fetching liked posts: $e');
      throw Exception('Failed to fetch liked posts: $e');
    }
  }
}
