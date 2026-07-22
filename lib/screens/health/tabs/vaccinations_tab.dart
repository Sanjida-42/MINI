import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/date_status.dart';
import '../../../models/pet.dart';
import '../../../models/vaccination.dart';
import '../../../services/health_service.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/shared/empty_state.dart';

class VaccinationsTab extends StatelessWidget {
  final Pet pet;
  final List<Vaccination> vaccinations;
  final VoidCallback onChanged;

  const VaccinationsTab({
    super.key,
    required this.pet,
    required this.vaccinations,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddVaccinationSheet(pet: pet),
    );
    if (added == true) onChanged();
  }

  Future<void> _delete(Vaccination v) async {
    await HealthService.deleteVaccination(v.id);
    await NotificationService.cancel(NotificationService.idFromUuid(v.id));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: vaccinations.isEmpty
          ? const EmptyState(
              icon: Icons.vaccines,
              title: 'No vaccinations recorded',
              subtitle: 'Tap + to add a vaccination record')
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vaccinations.length,
              itemBuilder: (_, i) {
                final v = vaccinations[i];
                final status = dueStatusFor(v.nextDue, now: DateTime.now());
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withAlpha(30),
                      child: const Icon(Icons.vaccines, color: Colors.teal),
                    ),
                    title: Text(v.vaccineName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Given: ${_fmt(v.dateGiven)}'),
                        if (v.nextDue != null)
                          Text('Next due: ${_fmt(v.nextDue!)}'),
                        if (v.vetName != null && v.vetName!.isNotEmpty)
                          Text('Vet: ${v.vetName}'),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (status == DueStatus.overdue)
                          const _MiniBadge('Overdue', Colors.red),
                        if (status == DueStatus.dueSoon)
                          const _MiniBadge('Soon', Colors.orange),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () => _delete(v),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniBadge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(12)),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.bold)),
      );
}

class _AddVaccinationSheet extends StatefulWidget {
  final Pet pet;
  const _AddVaccinationSheet({required this.pet});

  @override
  State<_AddVaccinationSheet> createState() => _AddVaccinationSheetState();
}

class _AddVaccinationSheetState extends State<_AddVaccinationSheet> {
  final _name = TextEditingController();
  final _vet = TextEditingController();
  DateTime _given = DateTime.now();
  DateTime? _nextDue;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _vet.dispose();
    super.dispose();
  }

  Future<void> _pickGiven() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _given,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _given = d);
  }

  Future<void> _pickNextDue() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _nextDue ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _nextDue = d);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      final v = Vaccination(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        vaccineName: _name.text.trim(),
        dateGiven: _given,
        nextDue: _nextDue,
        vetName: _vet.text.trim().isEmpty ? null : _vet.text.trim(),
      );
      await HealthService.addVaccination(v);
      if (_nextDue != null) {
        await NotificationService.scheduleVaccineReminder(
          id: NotificationService.idFromUuid(
              '${widget.pet.id}-${_name.text.trim()}-${_nextDue!.toIso8601String()}'),
          petName: widget.pet.name,
          vaccine: _name.text.trim(),
          dueDate: _nextDue!,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Vaccination',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Vaccine name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _vet,
              decoration: const InputDecoration(
                  labelText: 'Vet name (optional)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickGiven,
              icon: const Icon(Icons.event),
              label:
                  Text('Given: ${_given.day}/${_given.month}/${_given.year}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickNextDue,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(_nextDue == null
                  ? 'Set next due (schedules reminder)'
                  : 'Next due: ${_nextDue!.day}/${_nextDue!.month}/${_nextDue!.year}'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50)),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
