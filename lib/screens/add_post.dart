import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/widgets.dart';
import '../services/post_service.dart';
import '../services/storage_service.dart';

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  final _tagsController = TextEditingController();
  File? _image;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
    if (picked != null) setState(() => _image = File(picked.path));
  }

  List<String> _parseTags() => _tagsController.text
      .split(',')
      .map((t) => t.trim().replaceAll('#', ''))
      .where((t) => t.isNotEmpty)
      .toList();

  Future<void> _submitPost() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please login to post')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? imageUrl;
      if (_image != null) {
        imageUrl = await StorageService.uploadImage(
          bucket: 'pet-images',
          path: 'posts/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg',
          file: _image!,
        );
      }

      await PostService.createPost(
        userId: user.uid,
        content: _contentController.text,
        imageUrl: imageUrl,
        tags: _parseTags(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Post created successfully!'),
            backgroundColor: Colors.teal,
          ),
        );
        Navigator.pop(context, true); // Return true to signal refresh
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error creating post: $e')));
      }
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Create Post',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text(
                      'Share your thoughts',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Use @name to mention someone',
                      style: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    ),
                    const SizedBox(height: 20),
                    CustomTextField(
                      label: "What's on your mind?",
                      icon: Icons.edit_outlined,
                      maxLines: 6,
                      controller: _contentController,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter some content';
                        }
                        if (value.trim().length < 10) {
                          return 'Post must be at least 10 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    CustomTextField(
                      label: 'Tags (comma-separated, e.g. dogs, health)',
                      icon: Icons.tag,
                      controller: _tagsController,
                    ),
                    const SizedBox(height: 16),
                    // Image attachment
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: double.infinity,
                        height: 160,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[900] : Colors.grey[100],
                          borderRadius: BorderRadius.circular(15),
                          image: _image != null
                              ? DecorationImage(
                                  image: FileImage(_image!), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _image == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.add_photo_alternate_outlined,
                                      color: Colors.teal, size: 32),
                                  const SizedBox(height: 6),
                                  Text('Add a photo (optional)',
                                      style: TextStyle(
                                          color: isDark
                                              ? Colors.grey[400]
                                              : Colors.grey[600])),
                                ],
                              )
                            : Align(
                                alignment: Alignment.topRight,
                                child: IconButton(
                                  icon: const CircleAvatar(
                                    backgroundColor: Colors.black54,
                                    radius: 16,
                                    child: Icon(Icons.close,
                                        color: Colors.white, size: 18),
                                  ),
                                  onPressed: () =>
                                      setState(() => _image = null),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _isLoading
                        ? const Center(
                            child:
                                CircularProgressIndicator(color: Colors.teal))
                        : CustomButton(text: 'POST', onPressed: _submitPost),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
