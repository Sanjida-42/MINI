import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/responsive.dart';
import '../../models/event.dart';
import '../../services/event_service.dart';

class EventDetailScreen extends StatefulWidget {
  final Event event;
  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  String? _myRsvp;
  int _goingCount = 0;
  bool _loading = true;
  bool _busy = false;
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  Event get _e => widget.event;

  @override
  void initState() {
    super.initState();
    _loadRsvp();
  }

  Future<void> _loadRsvp() async {
    try {
      final results = await Future.wait([
        EventService.myRsvp(_e.id),
        EventService.goingCount(_e.id),
      ]);
      if (!mounted) return;
      setState(() {
        _myRsvp = results[0] as String?;
        _goingCount = results[1] as int;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setRsvp(String status) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_myRsvp == status) {
        await EventService.cancelRsvp(_e.id);
      } else {
        await EventService.rsvp(_e.id, status);
      }
      await _loadRsvp();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDirections() async {
    final url = _e.directionsUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not open maps')));
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await EventService.deleteEvent(_e.id);
      if (mounted) Navigator.pop(context);
    }
  }

  String _fmtDate(DateTime d) {
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ampm = d.hour < 12 ? 'AM' : 'PM';
    final min = d.minute.toString().padLeft(2, '0');
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year} · $h:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMine = _uid != null && _e.organizerId == _uid;
    final hasLocation = _e.lat != null && _e.lng != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Event'),
        actions: [
          if (isMine)
            IconButton(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline, color: Colors.red)),
        ],
      ),
      body: MaxWidthContainer(
        maxWidth: 800,
        child: ListView(
          children: [
            // Header image
            if (_e.imageUrl != null)
              Image.network(_e.imageUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _imgPlaceholder())
            else
              _imgPlaceholder(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_e.title,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _infoRow(Icons.event, _fmtDate(_e.eventDate)),
                  if (_e.locationArea != null && _e.locationArea!.isNotEmpty)
                    _infoRow(Icons.location_on, _e.locationArea!),
                  if (_e.organizerName != null)
                    _infoRow(Icons.person, 'By ${_e.organizerName}'),
                  _infoRow(Icons.people,
                      _loading ? 'Loading RSVPs…' : '$_goingCount going'),
                  const SizedBox(height: 16),
                  // RSVP buttons
                  Row(
                    children: [
                      Expanded(
                        child: _rsvpButton(
                            'Going', 'going', Icons.check_circle, Colors.teal),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _rsvpButton('Interested', 'interested',
                            Icons.star, Colors.orange),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_e.description.isNotEmpty) ...[
                    const Text('About',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(_e.description,
                        style: TextStyle(
                            color: theme.textTheme.bodyMedium?.color,
                            height: 1.5)),
                    const SizedBox(height: 20),
                  ],
                  if (hasLocation) ...[
                    const Text('Location',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        height: 180,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(_e.lat!, _e.lng!),
                            initialZoom: 14,
                            interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.none),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.minipaw.app',
                            ),
                            MarkerLayer(markers: [
                              Marker(
                                point: LatLng(_e.lat!, _e.lng!),
                                width: 40,
                                height: 40,
                                child: const Icon(Icons.location_on,
                                    color: Colors.red, size: 36),
                              ),
                            ]),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openDirections,
                        icon: const Icon(Icons.directions),
                        label: const Text('Get Directions'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rsvpButton(String label, String status, IconData icon, Color color) {
    final active = _myRsvp == status;
    return ElevatedButton.icon(
      onPressed: _busy ? null : () => _setRsvp(status),
      style: ElevatedButton.styleFrom(
        backgroundColor: active ? color : color.withAlpha(30),
        foregroundColor: active ? Colors.white : color,
        elevation: active ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label,
          style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        height: 200,
        color: Colors.teal.withAlpha(26),
        child: const Center(
            child: Icon(Icons.event, size: 64, color: Colors.teal)),
      );
}
