import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/responsive.dart';
import '../../models/lost_found_post.dart';
import '../../services/lost_found_service.dart';
import '../../widgets/shared/empty_state.dart';
import '../../widgets/shared/loading_shimmer.dart';
import 'add_lost_found.dart';

class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  List<LostFoundPost> _posts = [];
  bool _loading = true;
  String _filter = 'all'; // 'all' | 'lost' | 'found'
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final posts = await LostFoundService.getPosts(
          type: _filter == 'all' ? null : _filter);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
    }
  }

  Future<void> _add() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddLostFoundScreen()),
    );
    if (created == true) _load();
  }

  Future<void> _call(String contact) async {
    final uri = Uri.parse('tel:$contact');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not call $contact')));
      }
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
        title: const Text('Lost & Found',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add),
        label: const Text('Report'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _filterChip('All', 'all'),
              _filterChip('Lost', 'lost'),
              _filterChip('Found', 'found'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, _) => const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LoadingBox(height: 120, radius: 15),
                    ),
                  )
                : _posts.isEmpty
                    ? const EmptyState(
                        icon: Icons.pets,
                        title: 'No reports yet',
                        subtitle: 'Tap Report to post a lost or found pet')
                    : MaxWidthContainer(
                        child: RefreshIndicator(
                          onRefresh: _load,
                          color: Colors.teal,
                          child: GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 250,
                            ),
                            itemCount: _posts.length,
                            itemBuilder: (_, i) => _postCard(_posts[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: Colors.teal,
        labelStyle: TextStyle(
            color: selected ? Colors.white : null,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal),
        onSelected: (_) {
          setState(() => _filter = value);
          _load();
        },
      ),
    );
  }

  Widget _postCard(LostFoundPost p) {
    final theme = Theme.of(context);
    final isLost = p.type == 'lost';
    final badgeColor = isLost ? Colors.red : Colors.green;
    final resolved = p.status == 'resolved';
    final isMine = _uid != null && p.userId == _uid;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(15)),
                child: p.photoUrl != null
                    ? Image.network(p.photoUrl!,
                        height: 110,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _photoPlaceholder())
                    : _photoPlaceholder(),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(isLost ? 'LOST' : 'FOUND',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ),
              if (resolved)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20)),
                    child: const Text('Resolved',
                        style: TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${p.petName} · ${p.species}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  if (p.area.isNotEmpty)
                    Row(children: [
                      const Icon(Icons.location_on,
                          size: 13, color: Colors.grey),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(p.area,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: theme.textTheme.bodySmall?.color,
                                fontSize: 12)),
                      ),
                    ]),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(p.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: theme.textTheme.bodyMedium?.color,
                            fontSize: 12)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: p.contact.isEmpty
                              ? null
                              : () => _call(p.contact),
                          style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 4),
                              visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.phone, size: 14),
                          label: const Text('Contact',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      if (isMine)
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, size: 18),
                          onSelected: (v) async {
                            if (v == 'resolve') {
                              await LostFoundService.markResolved(p.id);
                            } else if (v == 'delete') {
                              await LostFoundService.deletePost(p.id);
                            }
                            _load();
                          },
                          itemBuilder: (_) => [
                            if (!resolved)
                              const PopupMenuItem(
                                  value: 'resolve',
                                  child: Text('Mark resolved')),
                            const PopupMenuItem(
                                value: 'delete', child: Text('Delete')),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
        height: 110,
        color: Colors.teal.withAlpha(26),
        child: const Center(
            child: Icon(Icons.pets, size: 40, color: Colors.teal)),
      );
}
