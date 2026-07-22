class VetClinic {
  final String id;
  final String name;
  final String area;
  final String address;
  final double lat;
  final double lng;
  final String phone;
  final List<String> services;
  final String hours;
  final double rating;

  /// Set by VetRepository after distance sorting. Null until then.
  double? distanceKm;

  VetClinic({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.lat,
    required this.lng,
    required this.phone,
    required this.services,
    required this.hours,
    required this.rating,
    this.distanceKm,
  });

  factory VetClinic.fromJson(Map<String, dynamic> json) {
    return VetClinic(
      id: json['id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String? ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      phone: json['phone'] as String? ?? '',
      services:
          (json['services'] as List?)?.map((e) => e.toString()).toList() ?? [],
      hours: json['hours'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    );
  }

  String get mapsQuery => '$name, $area, Dhaka';

  /// Directions to the clinic coordinates.
  String get directionsUrl =>
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';

  /// Search the clinic by name+area (resolves the real place even if
  /// stored coordinates are approximate).
  String get searchUrl =>
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(mapsQuery)}';

  String get distanceLabel =>
      distanceKm == null ? '' : '${distanceKm!.toStringAsFixed(1)} km';
}
