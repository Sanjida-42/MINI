import 'supabase_service.dart';
import '../models/vaccination.dart';
import '../models/medication.dart';
import '../models/weight_log.dart';

class HealthService {
  static final _client = SupabaseService.client;

  // ---- Vaccinations ----
  static Future<List<Vaccination>> getVaccinations(String petId) async {
    final res = await _client
        .from('vaccinations')
        .select('*')
        .eq('pet_id', petId)
        .order('date_given', ascending: false);
    return List<Map<String, dynamic>>.from(res)
        .map(Vaccination.fromMap)
        .toList();
  }

  static Future<void> addVaccination(Vaccination v) async {
    await _client.from('vaccinations').insert(v.toMap());
  }

  static Future<void> deleteVaccination(String id) async {
    await _client.from('vaccinations').delete().eq('id', id);
  }

  // ---- Medications ----
  static Future<List<Medication>> getMedications(String petId) async {
    final res = await _client
        .from('medications')
        .select('*')
        .eq('pet_id', petId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res)
        .map(Medication.fromMap)
        .toList();
  }

  static Future<Medication> addMedication(Medication m) async {
    final res =
        await _client.from('medications').insert(m.toMap()).select().single();
    return Medication.fromMap(res);
  }

  static Future<void> setMedicationActive(String id, bool active) async {
    await _client.from('medications').update({'active': active}).eq('id', id);
  }

  static Future<void> deleteMedication(String id) async {
    await _client.from('medications').delete().eq('id', id);
  }

  // ---- Weight ----
  static Future<List<WeightLog>> getWeightLogs(String petId) async {
    final res = await _client
        .from('weight_logs')
        .select('*')
        .eq('pet_id', petId)
        .order('recorded_at', ascending: true);
    return List<Map<String, dynamic>>.from(res)
        .map(WeightLog.fromMap)
        .toList();
  }

  static Future<void> addWeightLog(WeightLog w) async {
    await _client.from('weight_logs').insert(w.toMap());
  }

  static Future<void> deleteWeightLog(String id) async {
    await _client.from('weight_logs').delete().eq('id', id);
  }
}
