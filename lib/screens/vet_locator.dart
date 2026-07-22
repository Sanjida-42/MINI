import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/responsive.dart';
import '../models/vet_clinic.dart';
import '../services/vet_repository.dart';
import '../services/location_service.dart';
import '../widgets/shared/empty_state.dart';
import '../widgets/shared/loading_shimmer.dart';

class VetLocatorScreen extends StatefulWidget {
  const VetLocatorScreen({super.key});

  @override
  State<VetLocatorScreen> createState() => _VetLocatorScreenState();
}

class _VetLocatorScreenState extends State<VetLocatorScreen> {
  final _repo = VetRepository();
  final _location = LocationService();
  final _mapController = MapController();
  final _searchController = TextEditingController();

  static const _dhakaCenter = LatLng(23.7806, 90.4170);

  List<VetClinic> _all = [];
  List<VetClinic> _visible = [];
  List<String> _areas = ['All'];
  String _area = 'All';
  String _query = '';
  bool _loading = true;
  bool _locating = false;
  bool _nearMeActive = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final all = await _repo.loadAll();
      if (!mounted) return;
      setState(() {
        _all = all;
        _areas = _repo.areasOf(all);
        _visible = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load clinics: $e')));
    }
  }

  void _applyFilters() {
    var list = _repo.filter(_all, area: _area, query: _query);
    if (_nearMeActive && _all.isNotEmpty && _all.first.distanceKm != null) {
      list = list
        ..sort((a, b) =>
            (a.distanceKm ?? 1e9).compareTo(b.distanceKm ?? 1e9));
    }
    setState(() => _visible = list);
  }

  Future<void> _toggleNearMe() async {
    if (_nearMeActive) {
      setState(() {
        _nearMeActive = false;
        for (final c in _all) {
          c.distanceKm = null;
        }
      });
      _applyFilters();
      return;
    }

    setState(() => _locating = true);
    final result = await _location.resolve();
    if (!mounted) return;
    setState(() => _locating = false);

    switch (result.outcome) {
      case LocationOutcome.ok:
        final sorted = _repo.sortByDistance(_all, result.lat!, result.lng!);
        setState(() {
          _all = sorted;
          _nearMeActive = true;
        });
        _applyFilters();
        _mapController.move(LatLng(result.lat!, result.lng!), 13);
        break;
      case LocationOutcome.serviceDisabled:
        _toast('Location services are turned off.');
        break;
      case LocationOutcome.denied:
        _toast('Location permission denied.');
        break;
      case LocationOutcome.deniedForever:
        _toast('Enable location permission in settings to use Near Me.');
        break;
    }
  }

  void _toast(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Could not open: $url');
    }
  }

  void _showClinicSheet(VetClinic c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ClinicSheet(
        clinic: c,
        onCall: () => _openUrl('tel:${c.phone}'),
        onDirections: () => _openUrl(c.directionsUrl),
        onOpenMaps: () => _openUrl(c.searchUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWide = context.isWide;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Find a Vet',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? _buildLoading()
          : MaxWidthContainer(
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: _buildMap()),
                        Expanded(flex: 2, child: _buildListPane()),
                      ],
                    )
                  : Column(
                      children: [
                        SizedBox(height: 220, child: _buildMap()),
                        Expanded(child: _buildListPane()),
                      ],
                    ),
            ),
    );
  }

  Widget _buildLoading() => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LoadingBox(height: 84, radius: 15),
        ),
      );

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: const MapOptions(initialCenter: _dhakaCenter, initialZoom: 12),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.minipaw.app',
        ),
        MarkerLayer(
          markers: _visible
              .map((c) => Marker(
                    point: LatLng(c.lat, c.lng),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showClinicSheet(c),
                      child: const Icon(Icons.location_on,
                          color: Colors.teal, size: 36),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildListPane() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      children: [
        // Search + Near Me
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[900] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) {
                      _query = v;
                      _applyFilters();
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search clinic, area, service...',
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NearMeButton(
                active: _nearMeActive,
                loading: _locating,
                onTap: _toggleNearMe,
              ),
            ],
          ),
        ),
        // Area chips
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _areas.length,
            itemBuilder: (_, i) {
              final a = _areas[i];
              final selected = a == _area;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(a),
                  selected: selected,
                  selectedColor: Colors.teal,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal),
                  onSelected: (_) {
                    _area = a;
                    _applyFilters();
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _visible.isEmpty
              ? const EmptyState(
                  icon: Icons.local_hospital_outlined,
                  title: 'No clinics found',
                  subtitle: 'Try a different area or search term')
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _visible.length,
                  itemBuilder: (_, i) => _ClinicTile(
                      clinic: _visible[i],
                      onTap: () => _showClinicSheet(_visible[i])),
                ),
        ),
      ],
    );
  }
}

class _NearMeButton extends StatelessWidget {
  final bool active;
  final bool loading;
  final VoidCallback onTap;
  const _NearMeButton(
      {required this.active, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? Colors.teal : Colors.teal.withAlpha(30),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: loading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.teal))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.near_me,
                        size: 18,
                        color: active ? Colors.white : Colors.teal),
                    const SizedBox(width: 6),
                    Text('Near Me',
                        style: TextStyle(
                            color: active ? Colors.white : Colors.teal,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ClinicTile extends StatelessWidget {
  final VetClinic clinic;
  final VoidCallback onTap;
  const _ClinicTile({required this.clinic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.teal.withAlpha(isDark ? 51 : 26),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.medical_services, color: Colors.teal),
        ),
        title: Text(clinic.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${clinic.area} · ⭐ ${clinic.rating}'),
            if (clinic.distanceLabel.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(children: [
                  const Icon(Icons.near_me, size: 13, color: Colors.teal),
                  const SizedBox(width: 4),
                  Text(clinic.distanceLabel,
                      style: const TextStyle(
                          color: Colors.teal, fontWeight: FontWeight.w600)),
                ]),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ClinicSheet extends StatelessWidget {
  final VetClinic clinic;
  final VoidCallback onCall;
  final VoidCallback onDirections;
  final VoidCallback onOpenMaps;

  const _ClinicSheet({
    required this.clinic,
    required this.onCall,
    required this.onDirections,
    required this.onOpenMaps,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            Text(clinic.name,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${clinic.area} · ${clinic.address}',
                style: TextStyle(color: theme.textTheme.bodySmall?.color)),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.star, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text('${clinic.rating}'),
              const SizedBox(width: 16),
              const Icon(Icons.access_time, size: 16),
              const SizedBox(width: 4),
              Flexible(child: Text(clinic.hours)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: clinic.services
                  .map((s) => Chip(
                        label: Text(s),
                        backgroundColor: Colors.teal.withAlpha(26),
                        labelStyle: const TextStyle(color: Colors.teal),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCall,
                  icon: const Icon(Icons.phone),
                  label: const Text('Call'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDirections,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white),
                  icon: const Icon(Icons.directions),
                  label: const Text('Directions'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onOpenMaps,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Open in Google Maps'),
            ),
          ],
        ),
      ),
    );
  }
}
