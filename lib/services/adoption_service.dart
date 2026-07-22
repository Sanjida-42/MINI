import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'user_service.dart';
import '../core/app_log.dart';

class AdoptionService {
  static final _client = SupabaseService.client;

  /// Get all adoption listings
  static Future<List<Map<String, dynamic>>> getAdoptions() async {
    AppLog.d('AdoptionService: Fetching adoptions...');
    try {
      final response = await _client
          .from('adoptions')
          .select('*') // Removed strict users join to prevent RLS/FK errors
          .order('created_at', ascending: false);
      AppLog.d('AdoptionService: Fetched ${response.length} adoptions');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch adoptions: $e');
    }
  }

  /// Create adoption listing
  static Future<void> createAdoption({
    required String userId,
    required String petName,
    required String breed,
    required String age,
    required String description,
    String? imageUrl,
    String? location,
  }) async {
    try {
      await _client.from('adoptions').insert({
        'user_id': userId,
        'pet_name': petName,
        'breed': breed,
        'age': age,
        'description': description,
        'image_url': imageUrl,
        'location': location,
      });
      AppLog.d('AdoptionService: Adoption listing created successfully');
      AppLog.d('AdoptionService: Adoption listing created successfully');
    } on PostgrestException catch (e) {
      // Error 23503: Foreign Key Violation (User ID missing in public.users)
      if (e.code == '23503') {
        AppLog.d(
          'AdoptionService: Detected missing user profile (FK error). Attempting auto-fix...',
        );
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null && user.uid == userId) {
            await UserService.ensureProfile(
              userId: user.uid,
              email: user.email ?? 'no-email@example.com',
              name: user.displayName,
            );
            AppLog.d(
              'AdoptionService: Profile fixed. Retrying adoption creation...',
            );

            // Retry creation
            await _client.from('adoptions').insert({
              'user_id': userId,
              'pet_name': petName,
              'breed': breed,
              'age': age,
              'description': description,
              'image_url': imageUrl,
              'location': location,
            });
            AppLog.d('AdoptionService: Retry successful!');
            return;
          }
        } catch (repairError) {
          AppLog.e('AdoptionService: Auto-fix failed: $repairError');
        }
      }
      throw Exception(
        'Failed to create adoption: ${e.message} (Code: ${e.code})',
      );
    } catch (e) {
      throw Exception('Failed to create adoption: $e');
    }
  }

  /// Get user's own adoption listings
  static Future<List<Map<String, dynamic>>> getUserAdoptions(
    String userId,
  ) async {
    try {
      final response = await _client
          .from('adoptions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch user adoptions: $e');
    }
  }

  /// Delete adoption listing
  static Future<void> deleteAdoption(String adoptionId) async {
    try {
      await _client.from('adoptions').delete().eq('id', adoptionId);
    } catch (e) {
      throw Exception('Failed to delete adoption: $e');
    }
  }

  /// Update adoption listing
  static Future<void> updateAdoption({
    required String adoptionId,
    required String petName,
    required String breed,
    required String age,
    required String description,
    required String location,
    String? imageUrl,
  }) async {
    try {
      final updates = {
        'pet_name': petName,
        'breed': breed,
        'age': age,
        'description': description,
        'location': location,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (imageUrl != null) {
        updates['image_url'] = imageUrl;
      }

      await _client.from('adoptions').update(updates).eq('id', adoptionId);
    } catch (e) {
      throw Exception('Failed to update adoption: $e');
    }
  }

  /// Update adoption status (e.g., 'available', 'adopted')
  static Future<void> updateStatus({
    required String adoptionId,
    required String status,
  }) async {
    try {
      await _client
          .from('adoptions')
          .update({'status': status})
          .eq('id', adoptionId);
    } catch (e) {
      throw Exception('Failed to update status: $e');
    }
  }
}
