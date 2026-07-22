import 'package:flutter/material.dart';
import '../../models/pet.dart';
import '../../models/vaccination.dart';
import '../../models/medication.dart';
import '../../models/weight_log.dart';
import '../../services/health_service.dart';
import '../../services/pet_service.dart';
import 'pet_form.dart';
import 'tabs/overview_tab.dart';
import 'tabs/vaccinations_tab.dart';
import 'tabs/medications_tab.dart';
import 'tabs/weight_tab.dart';

class PetDashboardScreen extends StatefulWidget {
  final Pet pet;
  const PetDashboardScreen({super.key, required this.pet});

  @override
  State<PetDashboardScreen> createState() => _PetDashboardScreenState();
}

class _PetDashboardScreenState extends State<PetDashboardScreen> {
  late Pet _pet = widget.pet;
  List<Vaccination> _vaccinations = [];
  List<Medication> _medications = [];
  List<WeightLog> _weights = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        HealthService.getVaccinations(_pet.id),
        HealthService.getMedications(_pet.id),
        HealthService.getWeightLogs(_pet.id),
      ]);
      if (!mounted) return;
      setState(() {
        _vaccinations = results[0] as List<Vaccination>;
        _medications = results[1] as List<Medication>;
        _weights = results[2] as List<WeightLog>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
    }
  }

  Future<void> _editPet() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PetFormScreen(existing: _pet)),
    );
    if (updated == true) {
      final pets = await PetService.getPets();
      final fresh = pets.where((p) => p.id == _pet.id);
      if (fresh.isNotEmpty && mounted) setState(() => _pet = fresh.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(_pet.name),
          actions: [
            IconButton(
                onPressed: _editPet, icon: const Icon(Icons.edit_outlined)),
          ],
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Colors.teal,
            labelColor: Colors.teal,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Vaccinations'),
              Tab(text: 'Medications'),
              Tab(text: 'Weight'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.teal))
            : TabBarView(
                children: [
                  OverviewTab(
                    pet: _pet,
                    vaccinations: _vaccinations,
                    medications: _medications,
                    latestWeight: _weights.isNotEmpty ? _weights.last : null,
                  ),
                  VaccinationsTab(
                      pet: _pet,
                      vaccinations: _vaccinations,
                      onChanged: _loadAll),
                  MedicationsTab(
                      pet: _pet,
                      medications: _medications,
                      onChanged: _loadAll),
                  WeightTab(
                      pet: _pet, weights: _weights, onChanged: _loadAll),
                ],
              ),
      ),
    );
  }
}
