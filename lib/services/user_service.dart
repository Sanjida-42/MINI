import 'package:mini/services/supabase_service.dart';
import '../core/app_log.dart';

class UserService {
  static final _client = SupabaseService.client;

  /// Create user profile in Supabase (called after Firebase signup)
  static Future<void> createProfile({
    required String userId, // Firebase UID
    required String name,
    required String email,
    String? phone,
    String? avatarUrl,
  }) async {
    AppLog.d('UserService: Creating profile for ${AppLog.redact(userId)} (${AppLog.redact(email)})');
    try {
      await _client.from('users').insert({
        'id': userId,
        'name': name,
        'email': email,
        'phone': phone,
        'avatar_url': avatarUrl,
      });
      AppLog.d('UserService: Profile created successfully');
    } catch (e) {
      // If error is duplicate key, it means profile already exists, which is fine
      if (e.toString().contains('duplicate key value')) {
        AppLog.d('UserService: Profile already exists (duplicate key)');
        return;
      }
      AppLog.e('UserService: Failed to create profile: $e');
      throw Exception('Failed to create user profile: $e');
    }
  }

  /// Ensure profile exists (create if not found)
  static Future<void> ensureProfile({
    required String userId,
    required String email,
    String? name,
  }) async {
    AppLog.d('UserService: Ensuring profile exists for ${AppLog.redact(userId)}');
    try {
      final profile = await getProfile(userId);
      if (profile == null) {
        AppLog.d('UserService: Profile missing, creating now...');
        await createProfile(userId: userId, name: name ?? 'User', email: email);
      } else {
        AppLog.d('UserService: Profile already exists');
      }
    } catch (e) {
      AppLog.e('UserService: Error in ensureProfile: $e');
      // Attempt create anyway as fallback in case getProfile failed due to RLS but insert might work
      if (!e.toString().contains('duplicate key')) {
        try {
          await createProfile(
            userId: userId,
            name: name ?? 'User',
            email: email,
          );
        } catch (_) {}
      }
    }
  }

  /// Get user profile by ID
  static Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final response = await _client
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return response;
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  /// Update user profile
  static Future<void> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? avatarUrl,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

      await _client.from('users').update(updates).eq('id', userId);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Get user by ID (for display purposes)
  static Future<Map<String, dynamic>?> getUserById(String userId) async {
    return getProfile(userId);
  }
}
