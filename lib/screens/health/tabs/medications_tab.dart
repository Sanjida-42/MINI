import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/pet.dart';
import '../../../models/medication.dart';
import '../../../services/health_service.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/shared/empty_state.dart';

class MedicationsTab extends StatelessWidget {
  final Pet pet;
  final List<Medication> medications;
  final VoidCallback onChanged;

  const MedicationsTab({
    super.key,
    required this.pet,
    required this.medications,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddMedicationSheet(pet: pet),
    );
    if (added == true) onChanged();
  }

  Future<void> _toggle(Medication m) async {
    await HealthService.setMedicationActive(m.id, !m.active);
    if (m.active) {
      await NotificationService.cancel(NotificationService.idFromUuid(m.id));
    }
    onChanged();
  }

  Future<void> _delete(Medication m) async {
    await HealthService.deleteMedication(m.id);
    await NotificationService.cancel(NotificationService.idFromUuid(m.id));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final active = medications.where((m) => m.active).toList();
    final past = medications.where((m) => !m.active).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: medications.isEmpty
          ? const EmptyState(
              icon: Icons.medication,
              title: 'No medications',
              subtitle: 'Tap + to add a medication')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (active.isNotEmpty) ...[
                  const _Header('Active'),
                  ...active.map((m) => _MedTile(
                      med: m,
                      onToggle: () => _toggle(m),
                      onDelete: () => _delete(m))),
                ],
                if (past.isNotEmpty) ...[
                  const _Header('Past'),
                  ...past.map((m) => _MedTile(
                      med: m,
                      onToggle: () => _toggle(m),
                      onDelete: () => _delete(m))),
                ],
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.teal)),
      );
}

class _MedTile extends StatelessWidget {
  final Medication med;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  const _MedTile(
      {required this.med, required this.onToggle, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withAlpha(30),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(med.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (med.dosage != null) Text('Dosage: ${med.dosage}'),
            if (med.frequency != null) Text('Frequency: ${med.frequency}'),
            if (med.reminderTime != null)
              Text('Daily reminder: ${med.reminderTime}'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
                value: med.active,
                activeThumbColor: Colors.teal,
                onChanged: (_) => onToggle()),
            IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _AddMedicationSheet extends StatefulWidget {
  final Pet pet;
  const _AddMedicationSheet({required this.pet});

  @override
  State<_AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends State<_AddMedicationSheet> {
  final _name = TextEditingController();
  final _dosage = TextEditingController();
  final _frequency = TextEditingController();
  TimeOfDay? _reminder;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _frequency.dispose();
    super.dispose();
  }

  Future<void> _pickReminder() async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t != null) setState(() => _reminder = t);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      final reminderStr = _reminder == null
          ? null
          : '${_reminder!.hour.toString().padLeft(2, '0')}:${_reminder!.minute.toString().padLeft(2, '0')}';
      final med = Medication(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        name: _name.text.trim(),
        dosage: _dosage.text.trim().isEmpty ? null : _dosage.text.trim(),
        frequency:
            _frequency.text.trim().isEmpty ? null : _frequency.text.trim(),
        reminderTime: reminderStr,
        startDate: DateTime.now(),
      );
      final created = await HealthService.addMedication(med);
      if (_reminder != null) {
        await NotificationService.scheduleDailyMedReminder(
          id: NotificationService.idFromUuid(created.id),
          petName: widget.pet.name,
          medName: created.name,
          hour: _reminder!.hour,
          minute: _reminder!.minute,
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
            const Text('Add Medication',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Medication name',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _dosage,
              decoration: const InputDecoration(
                  labelText: 'Dosage (e.g. 5mg)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _frequency,
              decoration: const InputDecoration(
                  labelText: 'Frequency (e.g. Twice daily)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickReminder,
              icon: const Icon(Icons.alarm),
              label: Text(_reminder == null
                  ? 'Set daily reminder time (optional)'
                  : 'Reminder at ${_reminder!.format(context)}'),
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
