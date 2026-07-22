import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/widgets.dart';
import '../services/supabase_service.dart';
import '../services/article_service.dart';
import '../services/presence_service.dart';
import '../services/notification_feed_service.dart';
import '../core/debouncer.dart';
import '../core/responsive.dart';
import '../models/article.dart';
import '../widgets/shared/section_header.dart';
import '../widgets/shared/loading_shimmer.dart';
import '../widgets/shared/empty_state.dart';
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
  List<Article> _articles = [];
  List<Article> _featured = [];
  bool _isLoading = true;
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 300));

  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  int _unreadNotifs = 0;
  RealtimeChannel? _notifSub;

  @override
  void initState() {
    super.initState();
    _loadArticles();
    _setupRealtimeSubscription();
    final uid = _uid;
    if (uid != null) {
      PresenceService.start(uid);
      _loadUnread();
      _notifSub = NotificationFeedService.subscribe(uid, _loadUnread);
    }
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _notifSub?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadUnread() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final count = await NotificationFeedService.unreadCount(uid);
      if (mounted) setState(() => _unreadNotifs = count);
    } catch (_) {}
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
      final results = await Future.wait([
        _selectedCategory == 'All'
            ? ArticleService.getArticles()
            : ArticleService.getArticlesByCategory(_selectedCategory),
        ArticleService.getFeatured(),
      ]);
      if (!mounted) return;
      setState(() {
        _articles = results[0];
        _featured = results[1];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading articles: $e')));
    }
  }

  Future<void> _runSearch(String value) async {
    setState(() => _searchQuery = value);
    _debouncer.run(() async {
      if (value.trim().isEmpty) {
        _loadArticles();
        return;
      }
      setState(() => _isLoading = true);
      try {
        final results = await ArticleService.searchArticles(value);
        if (!mounted) return;
        setState(() {
          _articles = results;
          _isLoading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
      }
    });
  }

  void _onCategoryChanged(String category) {
    setState(() {
      _selectedCategory = category;
      _searchQuery = '';
    });
    _loadArticles();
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
                        onPressed: () =>
                            Navigator.pushNamed(context, '/chat_list'),
                        icon: const Icon(Icons.chat_bubble_outline),
                        color: theme.iconTheme.color,
                        tooltip: 'Messages',
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            onPressed: () {
                              Navigator.pushNamed(context, '/notifications')
                                  .then((_) => _loadUnread());
                            },
                            icon: const Icon(Icons.notifications_outlined),
                            color: theme.iconTheme.color,
                          ),
                          if (_unreadNotifs > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                    color: Colors.red, shape: BoxShape.circle),
                                constraints: const BoxConstraints(
                                    minWidth: 18, minHeight: 18),
                                child: Text(
                                  _unreadNotifs > 9 ? '9+' : '$_unreadNotifs',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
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
                      onChanged: _runSearch,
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
                    Icons.favorite_outline,
                    Colors.pink,
                    () => Navigator.pushNamed(context, '/health'),
                  ),
                  _buildFeatureCard(
                    'Diseases',
                    Icons.coronavirus_outlined,
                    Colors.blue,
                    () => Navigator.pushNamed(context, '/disease'),
                  ),
                  _buildFeatureCard(
                    'Safety',
                    Icons.emergency_outlined,
                    Colors.red,
                    () => Navigator.pushNamed(context, '/emergency'),
                  ),
                  _buildFeatureCard(
                    'Events',
                    Icons.event_outlined,
                    Colors.indigo,
                    () => Navigator.pushNamed(context, '/events'),
                  ),
                  _buildFeatureCard(
                    'Ask AI',
                    Icons.smart_toy_outlined,
                    Colors.deepPurple,
                    () => Navigator.pushNamed(context, '/ai'),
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
                  ? _buildShimmer()
                  : (_articles.isEmpty && _featured.isEmpty)
                  ? const EmptyState(
                      icon: Icons.article_outlined,
                      title: 'No articles found',
                      subtitle:
                          'Try adjusting your search or category filter',
                    )
                  : RefreshIndicator(
                      onRefresh: _loadArticles,
                      color: Colors.teal,
                      child: _buildFeed(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() => ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: 5,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: LoadingBox(height: 200, radius: 15),
        ),
      );

  Widget _buildFeed(BuildContext context) {
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);
    return MaxWidthContainer(
      child: CustomScrollView(
        slivers: [
          if (_featured.isNotEmpty && _searchQuery.isEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'Featured')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _featured.length,
                  itemBuilder: (_, i) => _buildFeaturedCard(_featured[i]),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'Latest Articles'),
            ),
          ],
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: columns == 1 ? 1.6 : 1.1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final a = _articles[index];
                  return ArticleCard(
                    title: a.title,
                    category: a.category,
                    date: a.createdAt != null
                        ? _formatDate(a.createdAt!.toIso8601String())
                        : 'Recent',
                    imageUrl: a.imageUrl,
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/article_details',
                      arguments: {
                        'id': a.id,
                        'title': a.title,
                        'content': a.content,
                        'category': a.category,
                        'image_url': a.imageUrl,
                        'created_at': a.createdAt?.toIso8601String(),
                      },
                    ),
                  );
                },
                childCount: _articles.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedCard(Article a) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/article_details',
        arguments: {
          'id': a.id,
          'title': a.title,
          'content': a.content,
          'category': a.category,
          'image_url': a.imageUrl,
          'created_at': a.createdAt?.toIso8601String(),
        },
      ),
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.teal,
          image: a.imageUrl != null
              ? DecorationImage(
                  image: NetworkImage(a.imageUrl!),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withAlpha(80), BlendMode.darken))
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(a.category,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 12)),
              ),
              const SizedBox(height: 8),
              Text(a.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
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
