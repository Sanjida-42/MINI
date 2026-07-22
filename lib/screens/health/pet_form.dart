import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/pet.dart';
import '../../services/pet_service.dart';

class PetFormScreen extends StatefulWidget {
  final Pet? existing;
  const PetFormScreen({super.key, this.existing});

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _breed = TextEditingController();
  String _species = 'Dog';
  String _gender = 'Unknown';
  DateTime? _birthDate;
  File? _photo;
  bool _saving = false;

  static const _speciesOptions = ['Dog', 'Cat', 'Bird', 'Rabbit', 'Other'];
  static const _genderOptions = ['Male', 'Female', 'Unknown'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _breed.text = e.breed ?? '';
      _species = _speciesOptions.contains(e.species) ? e.species : 'Other';
      _gender = e.gender ?? 'Unknown';
      _birthDate = e.birthDate;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (picked != null) setState(() => _photo = File(picked.path));
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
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
      if (widget.existing == null) {
        final pet = Pet(
          id: '',
          ownerId: uid,
          name: _name.text.trim(),
          species: _species,
          breed: _breed.text.trim().isEmpty ? null : _breed.text.trim(),
          gender: _gender,
          birthDate: _birthDate,
        );
        final created = await PetService.createPet(pet);
        if (_photo != null) {
          final url = await PetService.uploadPhoto(created.id, _photo!);
          await PetService.updatePet(created.id, {'photo_url': url});
        }
      } else {
        final id = widget.existing!.id;
        final changes = <String, dynamic>{
          'name': _name.text.trim(),
          'species': _species,
          'breed': _breed.text.trim().isEmpty ? null : _breed.text.trim(),
          'gender': _gender,
          'birth_date': _birthDate?.toIso8601String().split('T').first,
        };
        if (_photo != null) {
          changes['photo_url'] = await PetService.uploadPhoto(id, _photo!);
        }
        await PetService.updatePet(id, changes);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(isEdit ? 'Edit Pet' : 'Add Pet')),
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
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: Colors.teal.withAlpha(26),
                        backgroundImage:
                            _photo != null ? FileImage(_photo!) : null,
                        child: _photo == null
                            ? const Icon(Icons.add_a_photo,
                                color: Colors.teal, size: 32)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                        labelText: 'Name', border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Name is required'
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
                    controller: _breed,
                    decoration: const InputDecoration(
                        labelText: 'Breed (optional)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(
                        labelText: 'Gender', border: OutlineInputBorder()),
                    items: _genderOptions
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v ?? 'Unknown'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _pickBirthDate,
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(_birthDate == null
                        ? 'Set birth date (optional)'
                        : 'Born: ${_birthDate!.toIso8601String().split('T').first}'),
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
                          : Text(isEdit ? 'Save Changes' : 'Add Pet'),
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
