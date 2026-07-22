import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'storage_service.dart';
import '../models/lost_found_post.dart';

class LostFoundService {
  static final _client = SupabaseService.client;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// All posts, newest first. Optionally filter by type ('lost' | 'found').
  static Future<List<LostFoundPost>> getPosts({String? type}) async {
    var query = _client.from('lost_found').select('*');
    if (type != null) query = query.eq('type', type);
    final res = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res)
        .map(LostFoundPost.fromMap)
        .toList();
  }

  static Future<void> createPost(LostFoundPost post) async {
    await _client.from('lost_found').insert(post.toMap());
  }

  static Future<void> markResolved(String id) async {
    await _client.from('lost_found').update({'status': 'resolved'}).eq('id', id);
  }

  static Future<void> deletePost(String id) async {
    await _client.from('lost_found').delete().eq('id', id);
  }

  /// Reuses the existing 'pet-images' storage bucket (already policy-enabled
  /// by the adoption feature).
  static Future<String> uploadPhoto(String fileKey, File file) async {
    final uid = _uid ?? 'anon';
    final path = 'lost_found/$uid/$fileKey.jpg';
    return StorageService.uploadImage(
      bucket: 'pet-images',
      path: path,
      file: file,
    );
  }
}
