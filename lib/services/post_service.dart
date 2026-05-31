import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'user_service.dart';

class PostService {
  static final _client = SupabaseService.client;

  /// Get all forum posts
  static Future<List<Map<String, dynamic>>> getPosts() async {
    try {
      print('PostService: Fetching posts...');
      // Try fetching with all relations first
      // If this fails with "more than one relation", we need to know exactly why
      // For now, we print the raw error
      final response = await _client
          .from('posts')
          .select('*, users!posts_user_id_fkey(name), comments(count)')
          .order('created_at', ascending: false);

      print('PostService: Fetched ${response.length} posts');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('PostService: ERROR fetching posts: $e');
      if (e is PostgrestException) {
        print('Postgrest Error Details:');
        print('Code: ${e.code}');
        print('Message: ${e.message}');
        print('Details: ${e.details}');
        print('Hint: ${e.hint}');
      }
      rethrow; // Re-throw to show in UI
    }
  }

  /// Create a new post
  static Future<void> createPost({
    required String userId,
    required String content,
  }) async {
    print('PostService: Creating post...');
    try {
      await _client.from('posts').insert({
        'user_id': userId,
        'content': content,
      });
      print('PostService: Post created successfully');
    } on PostgrestException catch (e) {
      print('PostService: Postgrest Error during createPost!');
      print('Code: ${e.code}');
      print('Message: ${e.message}');
      print('Details: ${e.details}');
      print('Hint: ${e.hint}');

      // Error 23503: Foreign Key Violation (User ID missing in public.users)
      if (e.code == '23503') {
        print(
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
            print('PostService: Profile fixed. Retrying post creation...');

            // Retry creation
            await _client.from('posts').insert({
              'user_id': userId,
              'content': content,
            });
            print('PostService: Retry successful!');
            return;
          }
        } catch (repairError) {
          print('PostService: Auto-fix failed: $repairError');
        }
      }

      if (e.code == '42501' || e.code == '42205') {
        throw Exception(
          'SECURITY BLOCKED: RLS Policy. Run disable_rls.sql script in Supabase.',
        );
      }
      throw Exception('Database Error: ${e.message} (Code: ${e.code})');
    } catch (e) {
      print('PostService: Unknown error during createPost: $e');
      throw Exception('Failed to create post: $e');
    }
  }

  /// Get comments for a post
  static Future<List<Map<String, dynamic>>> getComments(String postId) async {
    try {
      print('PostService: Fetching comments for $postId...');
      final response = await _client
          .from('comments')
          .select('*, users(name)')
          .eq('post_id', postId)
          .order('created_at', ascending: true);
      print('PostService: Fetched ${response.length} comments');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('PostService: Error fetching comments: $e');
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
    } catch (e) {
      print('PostService: Error adding comment: $e');
      throw Exception('Failed to add comment: $e');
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
      print('PostService: Error deleting comment: $e');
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
      print('PostService: Post deleted successfully');
    } catch (e) {
      print('PostService: Error deleting post: $e');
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
      print('PostService: Post updated successfully');
    } catch (e) {
      print('PostService: Error updating post: $e');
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
      print('PostService: Error updating comment: $e');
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
      }
    } catch (e) {
      print('PostService: Error toggling like: $e');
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
      print('PostService: Error checking if liked: $e');
      return false;
    }
  }

  /// Get posts liked by user (for "Saved" screen)
  static Future<List<Map<String, dynamic>>> getLikedPosts(String userId) async {
    try {
      print('PostService: Fetching liked posts for $userId...');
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
      print('PostService: Fetched ${posts.length} liked posts');
      return posts;
    } catch (e) {
      print('PostService: Error fetching liked posts: $e');
      throw Exception('Failed to fetch liked posts: $e');
    }
  }
}
