class Vaccination {
  final String id;
  final String petId;
  final String createdBy;
  final String vaccineName;
  final DateTime dateGiven;
  final DateTime? nextDue;
  final String? vetName;
  final String? notes;
  final DateTime? createdAt;

  Vaccination({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.vaccineName,
    required this.dateGiven,
    this.nextDue,
    this.vetName,
    this.notes,
    this.createdAt,
  });

  factory Vaccination.fromMap(Map<String, dynamic> m) => Vaccination(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        vaccineName: m['vaccine_name'] as String? ?? '',
        dateGiven: DateTime.tryParse(m['date_given']?.toString() ?? '') ??
            DateTime.now(),
        nextDue: m['next_due'] != null
            ? DateTime.tryParse(m['next_due'].toString())
            : null,
        vetName: m['vet_name'] as String?,
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'vaccine_name': vaccineName,
        'date_given': dateGiven.toIso8601String().split('T').first,
        'next_due': nextDue?.toIso8601String().split('T').first,
        'vet_name': vetName,
        'notes': notes,
      };
}
