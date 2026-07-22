import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/lost_found_post.dart';
import '../../services/lost_found_service.dart';

class AddLostFoundScreen extends StatefulWidget {
  const AddLostFoundScreen({super.key});

  @override
  State<AddLostFoundScreen> createState() => _AddLostFoundScreenState();
}

class _AddLostFoundScreenState extends State<AddLostFoundScreen> {
  final _formKey = GlobalKey<FormState>();
  final _petName = TextEditingController();
  final _description = TextEditingController();
  final _area = TextEditingController();
  final _contact = TextEditingController();
  String _type = 'lost';
  String _species = 'Dog';
  File? _photo;
  bool _saving = false;

  static const _speciesOptions = ['Dog', 'Cat', 'Bird', 'Rabbit', 'Other'];

  @override
  void dispose() {
    _petName.dispose();
    _description.dispose();
    _area.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 900, imageQuality: 80);
    if (picked != null) setState(() => _photo = File(picked.path));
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
      String? photoUrl;
      if (_photo != null) {
        final key = _petName.text.trim().replaceAll(' ', '_');
        photoUrl = await LostFoundService.uploadPhoto('${key}_$_type', _photo!);
      }
      await LostFoundService.createPost(LostFoundPost(
        id: '',
        userId: uid,
        type: _type,
        petName: _petName.text.trim(),
        species: _species,
        description: _description.text.trim(),
        area: _area.text.trim(),
        contact: _contact.text.trim(),
        photoUrl: photoUrl,
      ));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to post: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Report Lost / Found')),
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
                  // Lost / Found toggle
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                          value: 'lost',
                          label: Text('Lost'),
                          icon: Icon(Icons.search)),
                      ButtonSegment(
                          value: 'found',
                          label: Text('Found'),
                          icon: Icon(Icons.pets)),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) =>
                        setState(() => _type = s.first),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: _pickPhoto,
                      child: Container(
                        width: double.infinity,
                        height: 160,
                        decoration: BoxDecoration(
                          color: Colors.teal.withAlpha(20),
                          borderRadius: BorderRadius.circular(15),
                          image: _photo != null
                              ? DecorationImage(
                                  image: FileImage(_photo!),
                                  fit: BoxFit.cover)
                              : null,
                        ),
                        child: _photo == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo,
                                      color: Colors.teal, size: 32),
                                  SizedBox(height: 8),
                                  Text('Add a photo (optional)',
                                      style: TextStyle(color: Colors.teal)),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _petName,
                    decoration: const InputDecoration(
                        labelText: 'Pet name / description',
                        border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _species,
                    decoration: const InputDecoration(
                        labelText: 'Species', border: OutlineInputBorder()),
                    items: _speciesOptions
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _species = v ?? 'Dog'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _area,
                    decoration: const InputDecoration(
                        labelText: 'Area / location (e.g. Gulshan)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'Details (color, size, when/where...)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contact,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'Contact number',
                        border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'A contact number helps people reach you'
                        : null,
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
                          : const Text('Post Report'),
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
