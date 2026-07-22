class LostFoundPost {
  final String id;
  final String userId;
  final String type; // 'lost' | 'found'
  final String petName;
  final String species;
  final String description;
  final String area;
  final String contact;
  final String? photoUrl;
  final String status; // 'open' | 'resolved'
  final DateTime? createdAt;

  LostFoundPost({
    required this.id,
    required this.userId,
    required this.type,
    required this.petName,
    required this.species,
    required this.description,
    required this.area,
    required this.contact,
    this.photoUrl,
    this.status = 'open',
    this.createdAt,
  });

  factory LostFoundPost.fromMap(Map<String, dynamic> m) => LostFoundPost(
        id: m['id']?.toString() ?? '',
        userId: m['user_id'] as String? ?? '',
        type: m['type'] as String? ?? 'lost',
        petName: m['pet_name'] as String? ?? 'Unknown',
        species: m['species'] as String? ?? 'Pet',
        description: m['description'] as String? ?? '',
        area: m['area'] as String? ?? '',
        contact: m['contact'] as String? ?? '',
        photoUrl: m['photo_url'] as String?,
        status: m['status'] as String? ?? 'open',
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  /// Insert payload (DB generates id + created_at).
  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'type': type,
        'pet_name': petName,
        'species': species,
        'description': description,
        'area': area,
        'contact': contact,
        'photo_url': photoUrl,
        'status': status,
      };
}
