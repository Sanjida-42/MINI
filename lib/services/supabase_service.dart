import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../core/app_log.dart';

class SupabaseService {
  static SupabaseClient? _client;

  static SupabaseClient get client {
    if (_client == null) {
      throw Exception(
        'Supabase not initialized. Call SupabaseService.initialize() first.',
      );
    }
    return _client!;
  }

  static Future<void> initialize() async {
    AppLog.d('SupabaseService: Initializing...');
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      AppLog.d('SupabaseService: Initialization successful');
    } catch (e) {
      AppLog.e('SupabaseService: Initialization failed: $e');
      rethrow;
    }
  }

  // Quick access getters
  static SupabaseClient get db => client;
  static SupabaseStorageClient get storage => client.storage;
  static RealtimeClient get realtime => client.realtime;
}
