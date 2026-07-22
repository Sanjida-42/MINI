import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/toxic_food.dart';

class ToxicFoodRepository {
  static const _assetPath = 'assets/data/toxic_foods.json';
  List<ToxicFood>? _cache;

  static List<ToxicFood> parse(String jsonStr) {
    final raw = json.decode(jsonStr) as List;
    return raw
        .map((e) => ToxicFood.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ToxicFood>> loadAll() async {
    if (_cache != null) return _cache!;
    final str = await rootBundle.loadString(_assetPath);
    _cache = parse(str);
    return _cache!;
  }

  List<String> categoriesOf(List<ToxicFood> all) {
    final set = all
        .map((f) => f.category)
        .where((c) => c != 'All')
        .toSet()
        .toList()
      ..sort();
    return ['All', ...set];
  }

  List<ToxicFood> filter(List<ToxicFood> all,
      {String? category, String query = ''}) {
    final q = query.trim().toLowerCase();
    return all.where((f) {
      final categoryOk = category == null ||
          category == 'All' ||
          f.category == category ||
          f.category == 'All';
      final queryOk = q.isEmpty ||
          f.name.toLowerCase().contains(q) ||
          f.symptoms.any((s) => s.toLowerCase().contains(q));
      return categoryOk && queryOk;
    }).toList();
  }
}
