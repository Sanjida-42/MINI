import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../core/geo.dart';
import '../models/vet_clinic.dart';

class VetRepository {
  static const _assetPath = 'assets/data/vet_clinics.json';
  List<VetClinic>? _cache;

  /// Pure parser — testable without Flutter bindings.
  static List<VetClinic> parse(String jsonStr) {
    final raw = json.decode(jsonStr) as List;
    return raw
        .map((e) => VetClinic.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<VetClinic>> loadAll() async {
    if (_cache != null) return _cache!;
    final str = await rootBundle.loadString(_assetPath);
    _cache = parse(str);
    return _cache!;
  }

  List<String> areasOf(List<VetClinic> all) {
    final set = all.map((c) => c.area).toSet().toList()..sort();
    return ['All', ...set];
  }

  List<VetClinic> filter(List<VetClinic> all,
      {String? area, String query = ''}) {
    final q = query.trim().toLowerCase();
    return all.where((c) {
      final areaOk = area == null || area == 'All' || c.area == area;
      final queryOk = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.area.toLowerCase().contains(q) ||
          c.services.any((s) => s.toLowerCase().contains(q));
      return areaOk && queryOk;
    }).toList();
  }

  List<VetClinic> sortByDistance(List<VetClinic> all, double lat, double lng) {
    final copy = List<VetClinic>.from(all);
    for (final c in copy) {
      c.distanceKm = haversineKm(lat, lng, c.lat, c.lng);
    }
    copy.sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
    return copy;
  }
}
