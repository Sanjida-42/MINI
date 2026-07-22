class Disease {
  final String id;
  final String name;
  final String category;
  final String severity; // 'High' | 'Medium' | 'Low'
  final String description;
  final List<String> symptoms;
  final String causes;
  final String treatment;
  final String prevention;

  Disease({
    required this.id,
    required this.name,
    required this.category,
    required this.severity,
    required this.description,
    required this.symptoms,
    required this.causes,
    required this.treatment,
    required this.prevention,
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    return Disease(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'All',
      severity: json['severity'] as String? ?? 'Low',
      description: json['description'] as String? ?? '',
      symptoms:
          (json['symptoms'] as List?)?.map((e) => e.toString()).toList() ?? [],
      causes: json['causes'] as String? ?? '',
      treatment: json['treatment'] as String? ?? '',
      prevention: json['prevention'] as String? ?? '',
    );
  }
}
