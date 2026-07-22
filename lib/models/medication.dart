class Medication {
  final String id;
  final String petId;
  final String createdBy;
  final String name;
  final String? dosage;
  final String? frequency;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? reminderTime; // 'HH:mm'
  final bool active;
  final String? notes;
  final DateTime? createdAt;

  Medication({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.name,
    this.dosage,
    this.frequency,
    this.startDate,
    this.endDate,
    this.reminderTime,
    this.active = true,
    this.notes,
    this.createdAt,
  });

  factory Medication.fromMap(Map<String, dynamic> m) => Medication(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        name: m['name'] as String? ?? '',
        dosage: m['dosage'] as String?,
        frequency: m['frequency'] as String?,
        startDate: m['start_date'] != null
            ? DateTime.tryParse(m['start_date'].toString())
            : null,
        endDate: m['end_date'] != null
            ? DateTime.tryParse(m['end_date'].toString())
            : null,
        reminderTime: m['reminder_time'] as String?,
        active: m['active'] as bool? ?? true,
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'start_date': startDate?.toIso8601String().split('T').first,
        'end_date': endDate?.toIso8601String().split('T').first,
        'reminder_time': reminderTime,
        'active': active,
        'notes': notes,
      };
}
