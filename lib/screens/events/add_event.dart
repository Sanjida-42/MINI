import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/event.dart';
import '../../services/event_service.dart';
import '../../services/user_service.dart';
import '../../services/location_service.dart';

class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _area = TextEditingController();
  final _location = LocationService();

  String _category = 'Meetup';
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  double? _lat;
  double? _lng;
  bool _locating = false;
  File? _photo;
  bool _saving = false;

  static const _categories = [
    'Meetup',
    'Adoption',
    'Vaccination',
    'Workshop',
    'Competition'
  ];

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1000, imageQuality: 80);
    if (picked != null) setState(() => _photo = File(picked.path));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final r = await _location.resolve();
    if (!mounted) return;
    setState(() => _locating = false);
    if (r.outcome == LocationOutcome.ok) {
      setState(() {
        _lat = r.lat;
        _lng = r.lng;
      });
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location pinned to this event')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get location')));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please sign in first.')));
      return;
    }
    setState(() => _saving = true);
    try {
      var organizerName = FirebaseAuth.instance.currentUser?.displayName;
      if (organizerName == null || organizerName.isEmpty) {
        final profile = await UserService.getProfile(uid);
        organizerName = profile?['name'] as String? ?? 'Organizer';
      }

      final eventDate = DateTime(
          _date.year, _date.month, _date.day, _time.hour, _time.minute);

      String? imageUrl;
      if (_photo != null) {
        final key = _title.text.trim().replaceAll(RegExp(r'\s+'), '_');
        imageUrl = await EventService.uploadPhoto(
            '${key}_${DateTime.now().millisecondsSinceEpoch}', _photo!);
      }

      final draft = Event(
        id: '',
        organizerId: uid,
        organizerName: organizerName,
        title: _title.text.trim(),
        description: _description.text.trim(),
        category: _category,
        eventDate: eventDate,
        locationArea: _area.text.trim().isEmpty ? null : _area.text.trim(),
        lat: _lat,
        lng: _lng,
        imageUrl: imageUrl,
      );
      await EventService.createEvent(draft);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to create: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Create Event')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: _pickPhoto,
                      child: Container(
                        width: double.infinity,
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.teal.withAlpha(20),
                          borderRadius: BorderRadius.circular(15),
                          image: _photo != null
                              ? DecorationImage(
                                  image: FileImage(_photo!), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _photo == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo,
                                      color: Colors.teal, size: 30),
                                  SizedBox(height: 6),
                                  Text('Add event photo (optional)',
                                      style: TextStyle(color: Colors.teal)),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(
                        labelText: 'Event title', border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Title is required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                        labelText: 'Category', border: OutlineInputBorder()),
                    items: _categories
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _category = v ?? 'Meetup'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text(
                              '${_date.day}/${_date.month}/${_date.year}'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.access_time, size: 18),
                          label: Text(_time.format(context)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _area,
                    decoration: const InputDecoration(
                        labelText: 'Location / area (e.g. Gulshan)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _locating ? null : _useCurrentLocation,
                    icon: _locating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(_lat != null
                            ? Icons.check_circle
                            : Icons.my_location),
                    label: Text(_lat != null
                        ? 'Location pinned ✓ (tap to update)'
                        : 'Pin current location (for map & directions)'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    maxLines: 4,
                    decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Text('Create Event'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
