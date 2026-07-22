import 'package:flutter/material.dart';
import '../../core/responsive.dart';
import '../../models/toxic_food.dart';
import '../../services/toxic_food_repository.dart';
import '../../widgets/shared/empty_state.dart';
import '../../widgets/shared/loading_shimmer.dart';

class ToxicFoodsScreen extends StatefulWidget {
  const ToxicFoodsScreen({super.key});

  @override
  State<ToxicFoodsScreen> createState() => _ToxicFoodsScreenState();
}

class _ToxicFoodsScreenState extends State<ToxicFoodsScreen> {
  final _repo = ToxicFoodRepository();
  List<ToxicFood> _all = [];
  List<ToxicFood> _visible = [];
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
          .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
    }
  }

  void _applyFilters() {
    setState(() {
      _visible = _repo.filter(_all, category: _category, query: _query);
    });
  }

  Color _severityColor(String s) {
    switch (s.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Toxic Foods',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? theme.colorScheme.surface : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                onChanged: (v) {
                  _query = v;
                  _applyFilters();
                },
                decoration: const InputDecoration(
                  hintText: 'Search foods or symptoms...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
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
                      padding: EdgeInsets.only(bottom: 12),
                      child: LoadingBox(height: 84, radius: 15),
                    ),
                  )
                : _visible.isEmpty
                    ? const EmptyState(
                        icon: Icons.no_food,
                        title: 'No foods found',
                        subtitle: 'Try a different search or category')
                    : MaxWidthContainer(
                        child: columns == 1
                            ? ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                itemCount: _visible.length,
                                itemBuilder: (_, i) =>
                                    _foodCard(_visible[i]),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 16,
                                  mainAxisExtent: 110,
                                ),
                                itemCount: _visible.length,
                                itemBuilder: (_, i) =>
                                    _foodCard(_visible[i]),
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _foodCard(ToxicFood f) {
    final theme = Theme.of(context);
    final color = _severityColor(f.severity);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.warning_amber_rounded, color: color),
        ),
        title: Text(f.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${f.category} · ${f.severity} risk'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetail(f),
      ),
    );
  }

  void _showDetail(ToxicFood f) {
    final theme = Theme.of(context);
    final color = _severityColor(f.severity);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, controller) => Container(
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
                    child: Text(f.name,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: color.withAlpha(30),
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('${f.severity} risk',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Toxic to: ${f.category}',
                  style: TextStyle(color: theme.textTheme.bodySmall?.color)),
              const SizedBox(height: 16),
              _title(theme, 'Symptoms'),
              const SizedBox(height: 6),
              ...f.symptoms.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6, right: 8),
                          child: Icon(Icons.circle, size: 6, color: Colors.red),
                        ),
                        Expanded(child: Text(s)),
                      ],
                    ),
                  )),
              const SizedBox(height: 16),
              _title(theme, 'Why it\'s dangerous'),
              const SizedBox(height: 5),
              Text(f.why,
                  style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color, height: 1.5)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.red.withAlpha(25),
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.emergency, color: Colors.red, size: 18),
                      SizedBox(width: 8),
                      Text('What to do',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.red)),
                    ]),
                    const SizedBox(height: 6),
                    Text(f.action,
                        style: TextStyle(
                            color: theme.textTheme.bodyMedium?.color,
                            height: 1.5)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(ThemeData theme, String t) => Text(t,
      style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: theme.textTheme.titleLarge?.color));
}
