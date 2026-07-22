class ToxicFood {
  final String id;
  final String name;
  final String category;
  final String severity; // 'High' | 'Medium' | 'Low'
  final List<String> symptoms;
  final String why;
  final String action;

  ToxicFood({
    required this.id,
    required this.name,
    required this.category,
    required this.severity,
    required this.symptoms,
    required this.why,
    required this.action,
  });

  factory ToxicFood.fromJson(Map<String, dynamic> json) {
    return ToxicFood(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'All',
      severity: json['severity'] as String? ?? 'Low',
      symptoms:
          (json['symptoms'] as List?)?.map((e) => e.toString()).toList() ?? [],
      why: json['why'] as String? ?? '',
      action: json['action'] as String? ?? '',
    );
  }
}
