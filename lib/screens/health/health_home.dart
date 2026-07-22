import 'package:flutter/material.dart';
import '../../core/responsive.dart';
import '../../models/pet.dart';
import '../../services/pet_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/shared/empty_state.dart';
import '../../widgets/shared/loading_shimmer.dart';
import 'pet_form.dart';
import 'pet_dashboard.dart';

class HealthHomeScreen extends StatefulWidget {
  const HealthHomeScreen({super.key});

  @override
  State<HealthHomeScreen> createState() => _HealthHomeScreenState();
}

class _HealthHomeScreenState extends State<HealthHomeScreen> {
  List<Pet> _pets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    NotificationService.requestPermission();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pets = await PetService.getPets();
      if (!mounted) return;
      setState(() {
        _pets = pets;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load pets: $e')));
    }
  }

  Future<void> _addPet() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PetFormScreen()),
    );
    if (created == true) _load();
  }

  void _openPet(Pet pet) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PetDashboardScreen(pet: pet)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pet Health',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPet,
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add),
        label: const Text('Add Pet'),
      ),
      body: _loading
          ? GridView.count(
              crossAxisCount: columns,
              padding: const EdgeInsets.all(16),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: List.generate(
                  4, (_) => const LoadingBox(height: 160, radius: 15)),
            )
          : _pets.isEmpty
              ? EmptyState(
                  icon: Icons.pets,
                  title: 'No pets yet',
                  subtitle: 'Add your first pet to start tracking their health',
                  action: ElevatedButton.icon(
                    onPressed: _addPet,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Pet'),
                  ),
                )
              : MaxWidthContainer(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _pets.length,
                    itemBuilder: (_, i) =>
                        _PetCard(pet: _pets[i], onTap: () => _openPet(_pets[i])),
                  ),
                ),
    );
  }
}

class _PetCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback onTap;
  const _PetCard({required this.pet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(15)),
                child: pet.photoUrl != null
                    ? Image.network(pet.photoUrl!,
                        width: double.infinity, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _placeholder())
                    : _placeholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text(pet.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(
                    [pet.species, if (pet.ageLabel != null) pet.ageLabel!]
                        .join(' · '),
                    style: TextStyle(color: theme.textTheme.bodySmall?.color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: Colors.teal.withAlpha(26),
        child: const Center(
            child: Icon(Icons.pets, size: 48, color: Colors.teal)),
      );
}
