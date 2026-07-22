class Pet {
  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String? breed;
  final String? gender;
  final DateTime? birthDate;
  final String weightUnit;
  final String? photoUrl;
  final DateTime? createdAt;

  Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    this.species = 'Dog',
    this.breed,
    this.gender,
    this.birthDate,
    this.weightUnit = 'kg',
    this.photoUrl,
    this.createdAt,
  });

  factory Pet.fromMap(Map<String, dynamic> m) => Pet(
        id: m['id']?.toString() ?? '',
        ownerId: m['owner_id'] as String? ?? '',
        name: m['name'] as String? ?? 'Pet',
        species: m['species'] as String? ?? 'Dog',
        breed: m['breed'] as String?,
        gender: m['gender'] as String?,
        birthDate: m['birth_date'] != null
            ? DateTime.tryParse(m['birth_date'].toString())
            : null,
        weightUnit: m['weight_unit'] as String? ?? 'kg',
        photoUrl: m['photo_url'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  /// Insert/update payload (DB generates id + created_at).
  Map<String, dynamic> toMap() => {
        'owner_id': ownerId,
        'name': name,
        'species': species,
        'breed': breed,
        'gender': gender,
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'weight_unit': weightUnit,
        'photo_url': photoUrl,
      };

  String? get ageLabel {
    if (birthDate == null) return null;
    final now = DateTime.now();
    var years = now.year - birthDate!.year;
    var months = now.month - birthDate!.month;
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years <= 0) return '$months mo';
    return '$years yr${months > 0 ? ' $months mo' : ''}';
  }
}
