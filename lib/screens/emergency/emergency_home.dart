import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/responsive.dart';
import '../../models/vet_clinic.dart';
import '../../services/vet_repository.dart';
import '../../services/location_service.dart';
import 'toxic_foods.dart';
import 'lost_found.dart';

class EmergencySafetyScreen extends StatefulWidget {
  const EmergencySafetyScreen({super.key});

  @override
  State<EmergencySafetyScreen> createState() => _EmergencySafetyScreenState();
}

class _EmergencySafetyScreenState extends State<EmergencySafetyScreen> {
  final _vetRepo = VetRepository();
  final _location = LocationService();

  void _toast(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Could not open: $url');
    }
  }

  void _openSosSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SosSheet(
        onEmergencyVets: _showEmergencyVets,
        onCallNational: () => _openUrl('tel:999'),
        onShareLocation: _shareLocation,
      ),
    );
  }

  Future<void> _showEmergencyVets() async {
    Navigator.pop(context); // close SOS sheet
    List<VetClinic> vets;
    try {
      final all = await _vetRepo.loadAll();
      vets = all
          .where((v) => v.services
              .any((s) => s.toLowerCase().contains('emergency')))
          .toList();
      // Best-effort: sort by distance if location is available.
      final loc = await _location.resolve();
      if (loc.outcome == LocationOutcome.ok) {
        vets = _vetRepo.sortByDistance(vets, loc.lat!, loc.lng!);
      }
    } catch (e) {
      _toast('Could not load emergency vets: $e');
      return;
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _EmergencyVetsSheet(
        vets: vets,
        onCall: (phone) => _openUrl('tel:$phone'),
      ),
    );
  }

  Future<void> _shareLocation() async {
    Navigator.pop(context); // close SOS sheet
    final loc = await _location.resolve();
    if (!mounted) return;
    if (loc.outcome != LocationOutcome.ok) {
      _toast('Enable location to share your position.');
      return;
    }
    final mapsUrl =
        'https://www.google.com/maps/search/?api=1&query=${loc.lat},${loc.lng}';
    await Share.share(
      'Pet emergency — my location: $mapsUrl',
      subject: 'My location',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Emergency & Safety',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: MaxWidthContainer(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // SOS card
            GestureDetector(
              onTap: _openSosSheet,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.red.withAlpha(80),
                        blurRadius: 16,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                          color: Colors.white24,
                          shape: BoxShape.circle),
                      child: const Icon(Icons.emergency,
                          color: Colors.white, size: 36),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pet Emergency?',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Tap for SOS actions — call a vet or share location',
                              style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              icon: Icons.no_food,
              color: Colors.orange,
              title: 'Toxic Foods',
              subtitle: 'Foods dangerous to your pet',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ToxicFoodsScreen())),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              icon: Icons.pets,
              color: Colors.teal,
              title: 'Lost & Found',
              subtitle: 'Report or find missing pets nearby',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LostFoundScreen())),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              icon: Icons.local_hospital,
              color: Colors.red,
              title: 'Emergency Vets',
              subtitle: 'Clinics offering emergency care',
              onTap: _showEmergencyVetsDirect,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEmergencyVetsDirect() async {
    // Same as _showEmergencyVets but without a SOS sheet to pop.
    List<VetClinic> vets;
    try {
      final all = await _vetRepo.loadAll();
      vets = all
          .where((v) =>
              v.services.any((s) => s.toLowerCase().contains('emergency')))
          .toList();
      final loc = await _location.resolve();
      if (loc.outcome == LocationOutcome.ok) {
        vets = _vetRepo.sortByDistance(vets, loc.lat!, loc.lng!);
      }
    } catch (e) {
      _toast('Could not load emergency vets: $e');
      return;
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _EmergencyVetsSheet(
        vets: vets,
        onCall: (phone) => _openUrl('tel:$phone'),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _SosSheet extends StatelessWidget {
  final VoidCallback onEmergencyVets;
  final VoidCallback onCallNational;
  final VoidCallback onShareLocation;

  const _SosSheet({
    required this.onEmergencyVets,
    required this.onCallNational,
    required this.onShareLocation,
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
          children: [
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10)),
            ),
            const Text('SOS — Emergency Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _SosButton(
              icon: Icons.local_hospital,
              color: Colors.red,
              label: 'Call Emergency Vet',
              onTap: onEmergencyVets,
            ),
            const SizedBox(height: 10),
            _SosButton(
              icon: Icons.phone_in_talk,
              color: Colors.deepOrange,
              label: 'Call National Emergency (999)',
              onTap: onCallNational,
            ),
            const SizedBox(height: 10),
            _SosButton(
              icon: Icons.my_location,
              color: Colors.teal,
              label: 'Share My Location',
              onTap: onShareLocation,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SosButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _SosButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
        label: Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _EmergencyVetsSheet extends StatelessWidget {
  final List<VetClinic> vets;
  final void Function(String phone) onCall;

  const _EmergencyVetsSheet({required this.vets, required this.onCall});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(10)),
              ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Emergency Vets',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: vets.isEmpty
                    ? const Center(child: Text('No emergency clinics found.'))
                    : ListView.builder(
                        controller: controller,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: vets.length,
                        itemBuilder: (_, i) {
                          final v = vets[i];
                          return Card(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0x1AF44336),
                                child: Icon(Icons.local_hospital,
                                    color: Colors.red),
                              ),
                              title: Text(v.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(v.distanceLabel.isNotEmpty
                                  ? '${v.area} · ${v.distanceLabel}'
                                  : v.area),
                              trailing: IconButton(
                                icon:
                                    const Icon(Icons.phone, color: Colors.teal),
                                onPressed: () => onCall(v.phone),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
