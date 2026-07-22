import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/pet.dart';
import '../../../models/weight_log.dart';
import '../../../services/health_service.dart';
import '../../../widgets/shared/empty_state.dart';

class WeightTab extends StatelessWidget {
  final Pet pet;
  final List<WeightLog> weights; // ascending by recordedAt
  final VoidCallback onChanged;

  const WeightTab({
    super.key,
    required this.pet,
    required this.weights,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddWeightSheet(pet: pet),
    );
    if (added == true) onChanged();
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
      body: weights.isEmpty
          ? const EmptyState(
              icon: Icons.monitor_weight,
              title: 'No weight records',
              subtitle: 'Tap + to log your pet\'s weight')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (weights.length >= 2)
                  SizedBox(height: 220, child: _Chart(weights: weights)),
                const SizedBox(height: 16),
                ...weights.reversed.map((w) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.withAlpha(30),
                          child: const Icon(Icons.monitor_weight,
                              color: Colors.orange),
                        ),
                        title: Text('${w.weight} ${w.unit}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${w.recordedAt.day}/${w.recordedAt.month}/${w.recordedAt.year}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () async {
                            await HealthService.deleteWeightLog(w.id);
                            onChanged();
                          },
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}

class _Chart extends StatelessWidget {
  final List<WeightLog> weights;
  const _Chart({required this.weights});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < weights.length; i++) {
      spots.add(FlSpot(i.toDouble(), weights[i].weight));
    }
    final minY = weights.map((w) => w.weight).reduce((a, b) => a < b ? a : b);
    final maxY = weights.map((w) => w.weight).reduce((a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        minY: (minY - 1).clamp(0, double.infinity),
        maxY: maxY + 1,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= weights.length) return const SizedBox();
                final d = weights[i].recordedAt;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${d.day}/${d.month}',
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.teal,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
                show: true, color: Colors.teal.withAlpha(30)),
          ),
        ],
      ),
    );
  }
}

class _AddWeightSheet extends StatefulWidget {
  final Pet pet;
  const _AddWeightSheet({required this.pet});

  @override
  State<_AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends State<_AddWeightSheet> {
  final _weight = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final value = double.tryParse(_weight.text.trim());
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid weight')));
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      await HealthService.addWeightLog(WeightLog(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        weight: value,
        unit: widget.pet.weightUnit,
        recordedAt: _date,
      ));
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
            const Text('Log Weight',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _weight,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText: 'Weight (${widget.pet.weightUnit})',
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text('Date: ${_date.day}/${_date.month}/${_date.year}'),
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
