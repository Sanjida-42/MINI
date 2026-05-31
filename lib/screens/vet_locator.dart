import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/widgets.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class VetLocatorScreen extends StatefulWidget {
  const VetLocatorScreen({super.key});

  @override
  State<VetLocatorScreen> createState() => _VetLocatorScreenState();
}

class _VetLocatorScreenState extends State<VetLocatorScreen> {
  // Default to a central location (e.g., City Center)
  // In a real app, use Geolocator to get current user position
  final LatLng _initialCenter = const LatLng(
    51.509364,
    -0.128928,
  ); // London example
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _allVets = [
    {
      'name': 'Dr. Sarah Wilson',
      'clinic': 'Paws & Claws Clinic',
      'rating': '4.8',
      'distance': '0.5 km',
      'location': const LatLng(51.509364, -0.128928),
      'phone': '555-0123',
    },
    {
      'name': 'Dr. John Doe',
      'clinic': 'Pet Care Center',
      'rating': '4.5',
      'distance': '1.2 km',
      'location': const LatLng(51.51, -0.13),
      'phone': '555-0124',
    },
    {
      'name': 'City Vet Hospital',
      'clinic': 'Emergency Care',
      'rating': '4.9',
      'distance': '2.5 km',
      'location': const LatLng(51.505, -0.125),
      'phone': '555-0125',
    },
  ];

  bool _isExpanded = false;
  List<Map<String, dynamic>> _filteredVets = [];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _filteredVets = List.from(_allVets);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredVets = _allVets.where((vet) {
        final name = vet['name'].toString().toLowerCase();
        final clinic = vet['clinic'].toString().toLowerCase();
        return name.contains(query) || clinic.contains(query);
      }).toList();
    });
  }

  Future<void> _launchDialer(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      // Use LaunchMode.externalApplication for better reliability with tel: links
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not launch dialer: $e')));
      }
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Map (Top Half)
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _isExpanded
                    ? 0
                    : MediaQuery.of(context).size.height * 0.4,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _initialCenter,
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.petcarehub.app',
                    ),
                    MarkerLayer(
                      markers: _filteredVets.map((vet) {
                        return Marker(
                          point: vet['location'] as LatLng,
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${vet['name']} at ${vet['clinic']}',
                                  ),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? theme.colorScheme.surface : Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black38 : Colors.black12,
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 15),
                      GestureDetector(
                        onVerticalDragEnd: (details) {
                          if (details.primaryVelocity! < 0) {
                            setState(() => _isExpanded = true);
                          } else if (details.primaryVelocity! > 0) {
                            setState(() => _isExpanded = false);
                          }
                        },
                        child: Container(
                          width: 50,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.grey[700] : Colors.grey[300],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Nearby Vets",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.titleLarge?.color,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _isExpanded = !_isExpanded;
                                  if (_isExpanded) {
                                    _searchController.clear();
                                  }
                                });
                                FocusScope.of(context).unfocus();
                              },
                              child: Text(
                                _isExpanded ? "Show Map" : "See All",
                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: _filteredVets.isEmpty
                            ? Center(
                                child: Text(
                                  'No vets found',
                                  style: TextStyle(
                                    color: theme.textTheme.bodyMedium?.color,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                itemCount: _filteredVets.length,
                                itemBuilder: (context, index) {
                                  final vet = _filteredVets[index];
                                  return VetCard(
                                    name: vet['name'],
                                    clinicName: vet['clinic'],
                                    distance: vet['distance'],
                                    rating: vet['rating'],
                                    onTap: () {
                                      setState(() => _isExpanded = false);
                                      _mapController.move(
                                        vet['location'],
                                        15.0,
                                      );
                                    },
                                    onPhoneTap: () =>
                                        _launchDialer(vet['phone']),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Search Bar Overlay
          if (!_isExpanded)
            Positioned(
              top: 50,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? theme.colorScheme.surface : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black38 : Colors.black12,
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search vets, clinics...',
                          hintStyle: TextStyle(
                            color: isDark ? Colors.grey[500] : Colors.grey[600],
                          ),
                          border: InputBorder.none,
                        ),
                        style: TextStyle(
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                    ),
                    const Icon(Icons.filter_list, color: Colors.teal),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
