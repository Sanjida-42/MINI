import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class StorageService {
  static final _storage = SupabaseService.storage;

  /// Upload image to Supabase Storage
  /// [bucket] - Storage bucket name (e.g., 'pet-images')
  /// [path] - File path in bucket (e.g., '${userId}/profile.jpg')
  /// [file] - Local file to upload
  /// Returns: Public URL of uploaded image
  static Future<String> uploadImage({
    required String bucket,
    required String path,
    required File file,
  }) async {
    try {
      await _storage
          .from(bucket)
          .upload(
            path,
            file,
            fileOptions: const FileOptions(
              upsert: true, // Overwrite if exists
            ),
          );

      // Get public URL
      final url = _storage.from(bucket).getPublicUrl(path);
      return url;
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }

  /// Delete image from storage
  static Future<void> deleteImage({
    required String bucket,
    required String path,
  }) async {
    try {
      await _storage.from(bucket).remove([path]);
    } catch (e) {
      throw Exception('Failed to delete image: $e');
    }
  }
}
