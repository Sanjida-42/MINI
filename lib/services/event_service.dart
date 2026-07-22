import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'storage_service.dart';
import '../models/event.dart';

class EventService {
  static final _client = SupabaseService.client;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// All events, soonest first. Optionally filter by category.
  static Future<List<Event>> getEvents({String? category}) async {
    var query = _client.from('events').select('*');
    if (category != null && category != 'All') {
      query = query.eq('category', category);
    }
    final res = await query.order('event_date', ascending: true);
    return List<Map<String, dynamic>>.from(res).map(Event.fromMap).toList();
  }

  static Future<Event> createEvent(Event event) async {
    final res =
        await _client.from('events').insert(event.toMap()).select().single();
    return Event.fromMap(res);
  }

  static Future<void> deleteEvent(String id) async {
    await _client.from('events').delete().eq('id', id);
  }

  // ---- RSVP ----

  /// Upsert the current user's RSVP for an event ('going' | 'interested').
  static Future<void> rsvp(String eventId, String status) async {
    final uid = _uid;
    if (uid == null) return;
    await _client.from('event_rsvps').upsert({
      'event_id': eventId,
      'user_id': uid,
      'status': status,
    }, onConflict: 'event_id,user_id');
  }

  static Future<void> cancelRsvp(String eventId) async {
    final uid = _uid;
    if (uid == null) return;
    await _client
        .from('event_rsvps')
        .delete()
        .eq('event_id', eventId)
        .eq('user_id', uid);
  }

  /// Current user's RSVP status for [eventId], or null.
  static Future<String?> myRsvp(String eventId) async {
    final uid = _uid;
    if (uid == null) return null;
    final res = await _client
        .from('event_rsvps')
        .select('status')
        .eq('event_id', eventId)
        .eq('user_id', uid)
        .maybeSingle();
    return res?['status'] as String?;
  }

  /// Number of users marked 'going'.
  static Future<int> goingCount(String eventId) async {
    final res = await _client
        .from('event_rsvps')
        .select('id')
        .eq('event_id', eventId)
        .eq('status', 'going');
    return (res as List).length;
  }

  static Future<String> uploadPhoto(String fileKey, File file) async {
    final uid = _uid ?? 'anon';
    final path = 'events/$uid/$fileKey.jpg';
    return StorageService.uploadImage(
      bucket: 'pet-images',
      path: path,
      file: file,
    );
  }
}
