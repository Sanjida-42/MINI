import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/disease.dart';

class DiseaseRepository {
  static const _assetPath = 'assets/data/diseases.json';
  List<Disease>? _cache;

  /// Pure parser — testable without Flutter bindings.
  static List<Disease> parse(String jsonStr) {
    final raw = json.decode(jsonStr) as List;
    return raw
        .map((e) => Disease.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Disease>> loadAll() async {
    if (_cache != null) return _cache!;
    final str = await rootBundle.loadString(_assetPath);
    _cache = parse(str);
    return _cache!;
  }

  List<String> categoriesOf(List<Disease> all) {
    // 'All' is a data category meaning "affects all species"; it's represented
    // by the leading 'All' chip, so exclude it from the derived species list.
    final set = all
        .map((d) => d.category)
        .where((c) => c != 'All')
        .toSet()
        .toList()
      ..sort();
    return ['All', ...set];
  }

  List<Disease> filter(List<Disease> all,
      {String? category, String query = ''}) {
    final q = query.trim().toLowerCase();
    return all.where((d) {
      // A species filter also includes universal ('All') diseases.
      final categoryOk = category == null ||
          category == 'All' ||
          d.category == category ||
          d.category == 'All';
      final queryOk = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.description.toLowerCase().contains(q) ||
          d.symptoms.any((s) => s.toLowerCase().contains(q));
      return categoryOk && queryOk;
    }).toList();
  }
}
