import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';

/// Adoption favorites (per-user saved listings).
class FavoriteService {
  static final _client = SupabaseService.client;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// The set of adoption ids the current user has favorited.
  static Future<Set<String>> getFavoriteIds() async {
    final uid = _uid;
    if (uid == null) return {};
    final res = await _client
        .from('adoption_favorites')
        .select('adoption_id')
        .eq('user_id', uid);
    return (res as List).map((e) => e['adoption_id'].toString()).toSet();
  }

  /// Toggle favorite; returns the new state (true = now favorited).
  static Future<bool> toggle(String adoptionId) async {
    final uid = _uid;
    if (uid == null) return false;
    final existing = await _client
        .from('adoption_favorites')
        .select('id')
        .eq('user_id', uid)
        .eq('adoption_id', adoptionId)
        .maybeSingle();
    if (existing != null) {
      await _client
          .from('adoption_favorites')
          .delete()
          .eq('user_id', uid)
          .eq('adoption_id', adoptionId);
      return false;
    } else {
      await _client
          .from('adoption_favorites')
          .insert({'user_id': uid, 'adoption_id': adoptionId});
      return true;
    }
  }
}
