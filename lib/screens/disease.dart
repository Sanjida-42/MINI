import 'package:flutter/material.dart';
import '../core/responsive.dart';
import '../models/disease.dart';
import '../services/disease_repository.dart';
import '../widgets/widgets.dart';
import '../widgets/shared/empty_state.dart';
import '../widgets/shared/loading_shimmer.dart';

class DiseaseScreen extends StatefulWidget {
  const DiseaseScreen({super.key});

  @override
  State<DiseaseScreen> createState() => _DiseaseScreenState();
}

class _DiseaseScreenState extends State<DiseaseScreen> {
  final _repo = DiseaseRepository();

  List<Disease> _all = [];
  List<Disease> _visible = [];
  List<String> _categories = ['All'];
  String _category = 'All';
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await _repo.loadAll();
      if (!mounted) return;
      setState(() {
        _all = all;
        _categories = _repo.categoriesOf(all);
        _visible = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load diseases: $e')));
    }
  }

  void _applyFilters() {
    setState(() {
      _visible = _repo.filter(_all, category: _category, query: _query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pet Health Wiki',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search
          Container(
            color: isDark ? theme.colorScheme.surface : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                onChanged: (value) {
                  _query = value;
                  _applyFilters();
                },
                decoration: InputDecoration(
                  hintText: 'Search symptoms or diseases...',
                  hintStyle: TextStyle(
                      color: isDark ? Colors.grey[500] : Colors.grey[600]),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Category chips (dynamic from data)
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final c = _categories[i];
                final selected = c == _category;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: selected,
                    selectedColor: Colors.teal,
                    labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal),
                    onSelected: (_) {
                      _category = c;
                      _applyFilters();
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: 6,
                    itemBuilder: (_, _) => const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: LoadingBox(height: 110, radius: 15),
                    ),
                  )
                : _visible.isEmpty
                    ? const EmptyState(
                        icon: Icons.coronavirus_outlined,
                        title: 'No diseases found',
                        subtitle: 'Try a different search or category')
                    : MaxWidthContainer(
                        child: columns == 1
                            ? ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                itemCount: _visible.length,
                                itemBuilder: (context, index) {
                                  final d = _visible[index];
                                  return DiseaseCard(
                                    name: d.name,
                                    severity: d.severity,
                                    description: d.description,
                                    onTap: () => _showDetails(d),
                                  );
                                },
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 16,
                                  mainAxisExtent: 200,
                                ),
                                itemCount: _visible.length,
                                itemBuilder: (context, index) {
                                  final d = _visible[index];
                                  return DiseaseCard(
                                    name: d.name,
                                    severity: d.severity,
                                    description: d.description,
                                    onTap: () => _showDetails(d),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  void _showDetails(Disease d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DiseaseDetailSheet(disease: d),
    );
  }
}

class _DiseaseDetailSheet extends StatelessWidget {
  final Disease disease;
  const _DiseaseDetailSheet({required this.disease});

  Color get _severityColor {
    switch (disease.severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(disease.name,
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: _severityColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('${disease.severity} risk',
                        style: TextStyle(
                            color: _severityColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(disease.category,
                  style: TextStyle(color: theme.textTheme.bodySmall?.color)),
              const SizedBox(height: 16),
              _section(theme, 'Overview', disease.description),
              if (disease.symptoms.isNotEmpty) ...[
                _sectionTitle(theme, 'Symptoms'),
                const SizedBox(height: 6),
                ...disease.symptoms.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 6, right: 8),
                            child: Icon(Icons.circle,
                                size: 6, color: Colors.teal),
                          ),
                          Expanded(
                            child: Text(s,
                                style: TextStyle(
                                    color: theme.textTheme.bodyMedium?.color,
                                    height: 1.4)),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 16),
              ],
              _section(theme, 'Causes', disease.causes),
              _section(theme, 'Treatment', disease.treatment),
              _section(theme, 'Prevention', disease.prevention),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.amber.withAlpha(30),
                    borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.amber, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This is general guidance. Always consult a licensed veterinarian for diagnosis and treatment.',
                        style: TextStyle(
                            color: theme.textTheme.bodySmall?.color,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(ThemeData theme, String title) => Text(title,
      style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: theme.textTheme.titleLarge?.color));

  Widget _section(ThemeData theme, String title, String body) {
    if (body.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(theme, title),
        const SizedBox(height: 5),
        Text(body,
            style: TextStyle(
                color: theme.textTheme.bodyMedium?.color, height: 1.5)),
        const SizedBox(height: 16),
      ],
    );
  }
}
