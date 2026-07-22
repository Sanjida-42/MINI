import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'storage_service.dart';
import '../models/pet.dart';

class PetService {
  static final _client = SupabaseService.client;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<List<Pet>> getPets() async {
    final uid = _uid;
    if (uid == null) return [];
    final res = await _client
        .from('pets')
        .select('*')
        .eq('owner_id', uid)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res).map(Pet.fromMap).toList();
  }

  static Future<Pet> createPet(Pet pet) async {
    final res =
        await _client.from('pets').insert(pet.toMap()).select().single();
    return Pet.fromMap(res);
  }

  static Future<void> updatePet(String id, Map<String, dynamic> changes) async {
    await _client.from('pets').update(changes).eq('id', id);
  }

  static Future<void> deletePet(String id) async {
    await _client.from('pets').delete().eq('id', id);
  }

  /// Uploads to the pet-photos bucket and returns a public URL.
  static Future<String> uploadPhoto(String fileKey, File file) async {
    final uid = _uid ?? 'anon';
    final path = '$uid/$fileKey.jpg';
    return StorageService.uploadImage(
      bucket: 'pet-photos',
      path: path,
      file: file,
    );
  }
}
