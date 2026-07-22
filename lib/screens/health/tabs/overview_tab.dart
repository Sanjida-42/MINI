import 'package:flutter/material.dart';
import '../../../core/date_status.dart';
import '../../../models/pet.dart';
import '../../../models/vaccination.dart';
import '../../../models/medication.dart';
import '../../../models/weight_log.dart';

class OverviewTab extends StatelessWidget {
  final Pet pet;
  final List<Vaccination> vaccinations;
  final List<Medication> medications;
  final WeightLog? latestWeight;

  const OverviewTab({
    super.key,
    required this.pet,
    required this.vaccinations,
    required this.medications,
    required this.latestWeight,
  });

  Vaccination? get _nextVaccine {
    final upcoming = vaccinations.where((v) => v.nextDue != null).toList()
      ..sort((a, b) => a.nextDue!.compareTo(b.nextDue!));
    return upcoming.isNotEmpty ? upcoming.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = _nextVaccine;
    final activeMeds = medications.where((m) => m.active).length;
    final status = dueStatusFor(next?.nextDue, now: now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _StatCard(
          icon: Icons.vaccines,
          color: _statusColor(status),
          title: 'Next vaccination',
          value: next == null
              ? 'None scheduled'
              : '${next.vaccineName} · ${_fmt(next.nextDue!)}',
          badge: _statusBadge(status),
        ),
        _StatCard(
          icon: Icons.medication,
          color: Colors.blue,
          title: 'Active medications',
          value: '$activeMeds active',
        ),
        _StatCard(
          icon: Icons.monitor_weight,
          color: Colors.orange,
          title: 'Latest weight',
          value: latestWeight == null
              ? 'No records'
              : '${latestWeight!.weight} ${latestWeight!.unit} · ${_fmt(latestWeight!.recordedAt)}',
        ),
        if (pet.ageLabel != null)
          _StatCard(
            icon: Icons.cake,
            color: Colors.purple,
            title: 'Age',
            value: pet.ageLabel!,
          ),
      ],
    );
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Color _statusColor(DueStatus s) {
    switch (s) {
      case DueStatus.overdue:
        return Colors.red;
      case DueStatus.dueSoon:
        return Colors.orange;
      case DueStatus.ok:
        return Colors.green;
      case DueStatus.none:
        return Colors.teal;
    }
  }

  Widget? _statusBadge(DueStatus s) {
    switch (s) {
      case DueStatus.overdue:
        return const _Badge(text: 'Overdue', color: Colors.red);
      case DueStatus.dueSoon:
        return const _Badge(text: 'Due soon', color: Colors.orange);
      default:
        return null;
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final Widget? badge;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withAlpha(30),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                          TextStyle(color: theme.textTheme.bodySmall?.color)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
            if (badge != null) badge!,
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}
