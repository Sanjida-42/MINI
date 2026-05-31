import 'package:flutter/material.dart';
import '../widgets/widgets.dart';
import '../services/supabase_service.dart';
import '../services/article_service.dart';
import 'search_screen.dart';
import 'saved_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomeFeed(),
    const SearchScreen(),
    const SavedScreen(),
    const Center(child: Text('Profile', style: TextStyle(fontSize: 24))),
  ];

  void _onItemTapped(int index) {
    if (index == 3) {
      Navigator.pushNamed(context, '/profile');
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            label: 'Saved',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomeFeed extends StatefulWidget {
  const HomeFeed({super.key});

  @override
  State<HomeFeed> createState() => _HomeFeedState();
}

class _HomeFeedState extends State<HomeFeed> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<Map<String, dynamic>> _articles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArticles();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    try {
      // Use Supabase streaming; any change to articles will trigger a refresh.
      SupabaseService.client.from('articles').stream(primaryKey: ['id']).listen(
        (_) {
          _loadArticles();
        },
      );
    } catch (e) {
      // If realtime fails, the feed still works via manual refresh
      debugPrint('HomeFeed: Failed to subscribe to realtime articles: $e');
    }
  }

  Future<void> _loadArticles() async {
    setState(() => _isLoading = true);
    try {
      final articles = _selectedCategory == 'All'
          ? await ArticleService.getArticles()
          : await ArticleService.getArticlesByCategory(_selectedCategory);

      if (mounted) {
        setState(() {
          _articles = articles;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading articles: $e')));
      }
    }
  }

  Future<void> _searchArticles() async {
    if (_searchQuery.isEmpty) {
      _loadArticles();
      return;
    }

    setState(() => _isLoading = true);
    try {
      final articles = await ArticleService.searchArticles(_searchQuery);
      if (mounted) {
        setState(() {
          _articles = articles;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onCategoryChanged(String category) {
    setState(() {
      _selectedCategory = category;
      _searchQuery = '';
    });
    _loadArticles();
  }

  List<Map<String, dynamic>> get _filteredArticles {
    if (_searchQuery.isEmpty) return _articles;

    return _articles.where((article) {
      final title = article['title']?.toString().toLowerCase() ?? '';
      final content = article['content']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();
      return title.contains(query) || content.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: isDark ? theme.colorScheme.surface : Colors.white,
              padding: const EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: 10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pet Care Hub',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/notifications');
                        },
                        icon: const Icon(Icons.notifications_outlined),
                        color: theme.iconTheme.color,
                      ),
                      IconButton(
                        onPressed: () async {
                          final result = await Navigator.pushNamed(
                            context,
                            '/add_article',
                          );
                          if (result == true) {
                            _loadArticles();
                          }
                        },
                        icon: const Icon(Icons.edit_note_outlined),
                        color: Colors.teal,
                        tooltip: 'Submit Article',
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  // Search Bar
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[900] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                        if (value.isEmpty) {
                          _loadArticles();
                        }
                      },
                      onSubmitted: (_) => _searchArticles(),
                      decoration: InputDecoration(
                        hintText: 'Search articles...',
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
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Quick Access Grid
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _buildFeatureCard(
                    'Forum',
                    Icons.forum_outlined,
                    Colors.purple,
                    () => Navigator.pushNamed(context, '/forum'),
                  ),
                  _buildFeatureCard(
                    'Adopt',
                    Icons.pets,
                    Colors.orange,
                    () => Navigator.pushNamed(context, '/adoption'),
                  ),
                  _buildFeatureCard(
                    'Vets',
                    Icons.local_hospital_outlined,
                    Colors.red,
                    () => Navigator.pushNamed(context, '/vet_locator'),
                  ),
                  _buildFeatureCard(
                    'Health',
                    Icons.medical_services_outlined,
                    Colors.blue,
                    () => Navigator.pushNamed(context, '/disease'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Category Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryChip('All'),
                    _buildCategoryChip('Dogs'),
                    _buildCategoryChip('Cats'),
                    _buildCategoryChip('Health'),
                    _buildCategoryChip('Training'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Articles List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    )
                  : _filteredArticles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.article_outlined,
                            size: 64,
                            color: isDark ? Colors.grey[700] : Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No articles found',
                            style: TextStyle(
                              fontSize: 18,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try adjusting your search or category filter',
                            style: TextStyle(
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadArticles,
                      color: Colors.teal,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _filteredArticles.length,
                        itemBuilder: (context, index) {
                          final article = _filteredArticles[index];
                          return ArticleCard(
                            title: article['title'] ?? 'Untitled',
                            category: article['category'] ?? 'General',
                            date: article['created_at'] != null
                                ? _formatDate(article['created_at'])
                                : 'Recent',
                            imageUrl: article['image_url'],
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                '/article_details',
                                arguments: article,
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String label) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = _selectedCategory == label;

    return GestureDetector(
      onTap: () => _onCategoryChanged(label),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.teal : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? null
              : Border.all(
                  color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.grey[300] : Colors.black87),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: color.withAlpha(isDark ? 51 : 26),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: theme.textTheme.bodyMedium?.color,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.month}/${date.day}/${date.year}';
      }
    } catch (e) {
      return 'Recent';
    }
  }
}
