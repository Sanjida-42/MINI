class Event {
  final String id;
  final String organizerId;
  final String? organizerName;
  final String title;
  final String description;
  final String category;
  final DateTime eventDate;
  final String? locationArea;
  final double? lat;
  final double? lng;
  final String? imageUrl;
  final DateTime? createdAt;

  Event({
    required this.id,
    required this.organizerId,
    this.organizerName,
    required this.title,
    required this.description,
    this.category = 'Meetup',
    required this.eventDate,
    this.locationArea,
    this.lat,
    this.lng,
    this.imageUrl,
    this.createdAt,
  });

  factory Event.fromMap(Map<String, dynamic> m) => Event(
        id: m['id']?.toString() ?? '',
        organizerId: m['organizer_id'] as String? ?? '',
        organizerName: m['organizer_name'] as String?,
        title: m['title'] as String? ?? 'Untitled',
        description: m['description'] as String? ?? '',
        category: m['category'] as String? ?? 'Meetup',
        eventDate: DateTime.tryParse(m['event_date']?.toString() ?? '') ??
            DateTime.now(),
        locationArea: m['location_area'] as String?,
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        imageUrl: m['image_url'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  /// Insert payload (DB generates id + created_at).
  Map<String, dynamic> toMap() => {
        'organizer_id': organizerId,
        'organizer_name': organizerName,
        'title': title,
        'description': description,
        'category': category,
        'event_date': eventDate.toIso8601String(),
        'location_area': locationArea,
        'lat': lat,
        'lng': lng,
        'image_url': imageUrl,
      };

  bool get isPast => eventDate.isBefore(DateTime.now());

  /// Directions deep link to the event coordinates (if present).
  String? get directionsUrl => (lat == null || lng == null)
      ? null
      : 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
}
