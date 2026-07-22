class WeightLog {
  final String id;
  final String petId;
  final String createdBy;
  final double weight;
  final String unit;
  final DateTime recordedAt;
  final String? notes;
  final DateTime? createdAt;

  WeightLog({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.weight,
    this.unit = 'kg',
    required this.recordedAt,
    this.notes,
    this.createdAt,
  });

  factory WeightLog.fromMap(Map<String, dynamic> m) => WeightLog(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        weight: (m['weight'] as num?)?.toDouble() ?? 0.0,
        unit: m['unit'] as String? ?? 'kg',
        recordedAt: DateTime.tryParse(m['recorded_at']?.toString() ?? '') ??
            DateTime.now(),
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'weight': weight,
        'unit': unit,
        'recorded_at': recordedAt.toIso8601String().split('T').first,
        'notes': notes,
      };
}
