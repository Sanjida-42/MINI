import 'package:flutter/material.dart';
import '../widgets/widgets.dart';

class DiseaseScreen extends StatefulWidget {
  const DiseaseScreen({super.key});

  @override
  State<DiseaseScreen> createState() => _DiseaseScreenState();
}

class _DiseaseScreenState extends State<DiseaseScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<Map<String, String>> _allDiseases = [
    {
      'name': 'Parvovirus',
      'severity': 'High',
      'category': 'Dogs',
      'description':
          'A highly contagious virus affecting dogs. Symptoms include lethargy, vomiting, fever, and bloody diarrhea. Immediate vet attention required.',
    },
    {
      'name': 'Fleas & Ticks',
      'severity': 'Low',
      'category': 'All',
      'description':
          'External parasites that cause itching, irritation, and can transmit diseases. Preventative treatments are available.',
    },
    {
      'name': 'Feline Leukemia (FeLV)',
      'severity': 'High',
      'category': 'Cats',
      'description':
          'A virus that infects cats, weakening the immune system. Transmitted through close contact. Vaccination is key.',
    },
    {
      'name': 'Kennel Cough',
      'severity': 'Medium',
      'category': 'Dogs',
      'description':
          'Infectious bronchitis in dogs characterized by a harsh, hacking cough. Often resolves on its own but may need medication.',
    },
    {
      'name': 'Ear Mites',
      'severity': 'Low',
      'category': 'Cats',
      'description':
          'Microscopic parasites that live in the ears of cats and dogs, causing itching and black debris.',
    },
    {
      'name': 'Psittacosis',
      'severity': 'Medium',
      'category': 'Birds',
      'description':
          'Bacterial infection in birds that can spread to humans. Causes respiratory issues and requires antibiotic treatment.',
    },
    {
      'name': 'Metabolic Bone Disease',
      'severity': 'High',
      'category': 'Reptiles',
      'description':
          'Common in reptiles due to calcium/vitamin D deficiency. Leads to soft bones and deformities.',
    },
  ];

  List<Map<String, String>> get _filteredDiseases {
    return _allDiseases.where((disease) {
      final matchesSearch =
          disease['name']!.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          disease['description']!.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
      final matchesCategory =
          _selectedCategory == 'All' ||
          disease['category'] == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Pet Health Wiki',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? theme.colorScheme.surface : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[900] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search symptoms or diseases...',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.grey[500] : Colors.grey[600],
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildFilterChip('All'),
                _buildFilterChip('Dogs'),
                _buildFilterChip('Cats'),
                _buildFilterChip('Birds'),
                _buildFilterChip('Reptiles'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _filteredDiseases.isEmpty
                ? Center(
                    child: Text(
                      'No diseases found matching your search.',
                      style: TextStyle(
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _filteredDiseases.length,
                    itemBuilder: (context, index) {
                      final disease = _filteredDiseases[index];
                      return DiseaseCard(
                        name: disease['name']!,
                        severity: disease['severity']!,
                        description: disease['description']!,
                        onTap: () => _showDiseaseDetails(
                          context,
                          disease['name']!,
                          disease['description']!,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = _selectedCategory == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = label;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        child: Chip(
          label: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.grey[300] : Colors.black87),
            ),
          ),
          backgroundColor: isSelected ? Colors.teal : theme.cardColor,
          side: isSelected
              ? BorderSide.none
              : BorderSide(
                  color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                ),
        ),
      ),
    );
  }

  void _showDiseaseDetails(
    BuildContext context,
    String title,
    String description,
  ) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Overview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Treatment/Action',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Consult your veterinarian immediately. Keep the pet hydrated and isolated from other animals.',
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }
}
