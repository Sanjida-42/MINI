import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../widgets/widgets.dart';
import '../../services/adoption_service.dart';
import '../../services/storage_service.dart';

class AddAdoptionScreen extends StatefulWidget {
  final Map<String, dynamic>? existingAdoption;

  const AddAdoptionScreen({super.key, this.existingAdoption});

  @override
  State<AddAdoptionScreen> createState() => _AddAdoptionScreenState();
}

class _AddAdoptionScreenState extends State<AddAdoptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _petNameController;
  late TextEditingController _breedController;
  late TextEditingController _ageController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  File? _selectedImage;
  String? _existingImageUrl;
  bool _isLoading = false;
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final data = widget.existingAdoption ?? {};
    _petNameController = TextEditingController(text: data['pet_name'] ?? '');
    _breedController = TextEditingController(text: data['breed'] ?? '');
    _ageController = TextEditingController(text: data['age'] ?? '');
    _descriptionController = TextEditingController(
      text: data['description'] ?? '',
    );
    _locationController = TextEditingController(text: data['location'] ?? '');
    _existingImageUrl = data['image_url'];
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to upload a pet')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? imageUrl = _existingImageUrl;

      // Upload image if selected
      if (_selectedImage != null) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = '${user.uid}/$timestamp.jpg';
        imageUrl = await StorageService.uploadImage(
          bucket: 'pet-images',
          path: path,
          file: _selectedImage!,
        );
      }

      final isEditing = widget.existingAdoption != null;

      if (isEditing) {
        await AdoptionService.updateAdoption(
          adoptionId: widget.existingAdoption!['id'],
          petName: _petNameController.text.trim(),
          breed: _breedController.text.trim(),
          age: _ageController.text.trim(),
          description: _descriptionController.text.trim(),
          location: _locationController.text.trim(),
          imageUrl: imageUrl,
        );
      } else {
        await AdoptionService.createAdoption(
          userId: user.uid,
          petName: _petNameController.text.trim(),
          breed: _breedController.text.trim(),
          age: _ageController.text.trim(),
          description: _descriptionController.text.trim(),
          location: _locationController.text.isEmpty
              ? null
              : _locationController.text.trim(),
          imageUrl: imageUrl,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Adoption listing updated!'
                  : 'Pet uploaded successfully!',
            ),
            backgroundColor: Colors.teal,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  void dispose() {
    _petNameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEditing = widget.existingAdoption != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Adoption' : 'Upload Pet for Adoption',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Pet Photo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? theme.colorScheme.surface : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                    ),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(_selectedImage!, fit: BoxFit.cover),
                        )
                      : (_existingImageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.network(
                                  _existingImageUrl!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo,
                                    size: 50,
                                    color: isDark
                                        ? Colors.grey[600]
                                        : Colors.grey[400],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Tap to select photo',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.grey[500]
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              )),
                ),
              ),
              const SizedBox(height: 30),
              CustomTextField(
                label: 'Pet Name',
                icon: Icons.pets,
                controller: _petNameController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter pet name';
                  }
                  return null;
                },
              ),
              CustomTextField(
                label: 'Breed',
                icon: Icons.category,
                controller: _breedController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter breed';
                  }
                  return null;
                },
              ),
              CustomTextField(
                label: 'Age (e.g., "2 years")',
                icon: Icons.cake,
                controller: _ageController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter age';
                  }
                  return null;
                },
              ),
              CustomTextField(
                label: 'Location (optional)',
                icon: Icons.location_on,
                controller: _locationController,
              ),
              CustomTextField(
                label: 'Description',
                icon: Icons.description,
                maxLines: 5,
                controller: _descriptionController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a description';
                  }
                  if (value.trim().length < 20) {
                    return 'Description must be at least 20 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),
              _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    )
                  : CustomButton(
                      text: isEditing ? 'UPDATE PET' : 'UPLOAD PET',
                      onPressed: _submit,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
