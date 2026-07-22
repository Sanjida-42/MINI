import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/adoption_service.dart';
import '../../services/favorite_service.dart';
import '../chat/chat_screens.dart';
import 'add_adoption.dart'; // Import for AddAdoptionScreen if needed explicitly or via route

class AdoptionScreen extends StatefulWidget {
  const AdoptionScreen({super.key});

  @override
  State<AdoptionScreen> createState() => _AdoptionScreenState();
}

class _AdoptionScreenState extends State<AdoptionScreen> {
  List<Map<String, dynamic>> _adoptions = [];
  Set<String> _favoriteIds = {};
  bool _isLoading = true;
  String? _currentUserId;
  String _searchQuery = '';
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _loadAdoptions();
  }

  Future<void> _loadAdoptions() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        AdoptionService.getAdoptions(),
        FavoriteService.getFavoriteIds(),
      ]);
      if (mounted) {
        setState(() {
          _adoptions = results[0] as List<Map<String, dynamic>>;
          _favoriteIds = results[1] as Set<String>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading adoptions: $e')));
      }
    }
  }

  Future<void> _toggleFavorite(String adoptionId) async {
    // Optimistic update.
    final wasFav = _favoriteIds.contains(adoptionId);
    setState(() {
      if (wasFav) {
        _favoriteIds.remove(adoptionId);
      } else {
        _favoriteIds.add(adoptionId);
      }
    });
    try {
      await FavoriteService.toggle(adoptionId);
    } catch (e) {
      if (mounted) {
        setState(() {
          if (wasFav) {
            _favoriteIds.add(adoptionId);
          } else {
            _favoriteIds.remove(adoptionId);
          }
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  List<Map<String, dynamic>> get _filteredAdoptions {
    final q = _searchQuery.trim().toLowerCase();
    return _adoptions.where((a) {
      final id = a['id']?.toString() ?? '';
      final favOk = !_favoritesOnly || _favoriteIds.contains(id);
      final queryOk = q.isEmpty ||
          (a['pet_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (a['breed']?.toString().toLowerCase().contains(q) ?? false) ||
          (a['location']?.toString().toLowerCase().contains(q) ?? false);
      return favOk && queryOk;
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
          'Adopt a Friend',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _adoptions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.pets,
                          size: 64,
                          color:
                              isDark ? Colors.grey[700] : Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('No pets available for adoption',
                          style: TextStyle(
                              fontSize: 18,
                              color: theme.textTheme.bodyLarge?.color)),
                      const SizedBox(height: 8),
                      Text('Be the first to list a pet!',
                          style: TextStyle(
                              color: theme.textTheme.bodySmall?.color)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    _buildFilterBar(),
                    Expanded(child: _buildGrid()),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (_currentUserId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please login to upload a pet')),
            );
            return;
          }
          final result = await Navigator.pushNamed(context, '/add_adoption');
          if (result == true) {
            _loadAdoptions();
          }
        },
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add_a_photo, color: Colors.white),
        label: const Text('Upload Pet', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildFilterBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: const InputDecoration(
                  hintText: 'Search name, breed, area...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Favorites'),
            avatar: Icon(
                _favoritesOnly ? Icons.favorite : Icons.favorite_border,
                size: 18,
                color: _favoritesOnly ? Colors.white : Colors.red),
            selected: _favoritesOnly,
            selectedColor: Colors.red,
            labelStyle: TextStyle(
                color: _favoritesOnly ? Colors.white : null,
                fontWeight:
                    _favoritesOnly ? FontWeight.bold : FontWeight.normal),
            onSelected: (v) => setState(() => _favoritesOnly = v),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final cols = width < 600 ? 2 : (width < 1024 ? 3 : 4);
    final items = _filteredAdoptions;

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadAdoptions,
        color: Colors.teal,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            Center(
              child: Text(
                _favoritesOnly
                    ? 'No favorites yet — tap the ♥ on a pet'
                    : 'No pets match your search',
                style: TextStyle(color: theme.textTheme.bodySmall?.color),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAdoptions,
      color: Colors.teal,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              childAspectRatio: 0.70,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _buildAdoptionCard(items[index]),
          ),
        ),
      ),
    );
  }

  Widget _buildAdoptionCard(Map<String, dynamic> adoption) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOwner =
        _currentUserId != null && adoption['user_id'] == _currentUserId;
    final status = adoption['status'] as String? ?? 'available';
    final isAdopted = status.toLowerCase() == 'adopted';
    final id = adoption['id']?.toString() ?? '';
    final isFav = _favoriteIds.contains(id);

    return GestureDetector(
      onTap: () => _showPetDetails(adoption),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : Colors.grey.withAlpha(26),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: adoption['image_url'] != null
                        ? Image.network(
                            adoption['image_url'],
                            fit: BoxFit.cover,
                            color: isAdopted
                                ? Colors.grey.withValues(alpha: 0.7)
                                : null,
                            colorBlendMode: isAdopted
                                ? BlendMode.saturation
                                : null,
                            errorBuilder: (_, _, _) => Container(
                              color: isDark
                                  ? Colors.grey[800]
                                  : Colors.grey[300],
                              child: Icon(
                                Icons.pets,
                                size: 50,
                                color: isDark
                                    ? Colors.grey[600]
                                    : Colors.grey[500],
                              ),
                            ),
                          )
                        : Container(
                            color: isDark ? Colors.grey[800] : Colors.grey[300],
                            child: Icon(
                              Icons.pets,
                              size: 50,
                              color: isDark
                                  ? Colors.grey[600]
                                  : Colors.grey[500],
                            ),
                          ),
                  ),
                  // Status Badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isAdopted
                            ? Colors.black.withValues(alpha: 0.7)
                            : Colors.teal.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAdopted ? Icons.check_circle : Icons.pets,
                            color: Colors.white,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isAdopted ? 'ADOPTED' : 'AVAILABLE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isOwner)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _toggleFavorite(id),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              (isDark ? Colors.black : Colors.white)
                                  .withValues(alpha: 0.85),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: Colors.red,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  if (isOwner)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: (isDark ? Colors.black : Colors.white)
                            .withValues(alpha: 0.9),
                        radius: 16,
                        child: PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.more_horiz,
                            size: 20,
                            color: theme.iconTheme.color,
                          ),
                          onSelected: (value) async {
                            if (value == 'edit') {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddAdoptionScreen(
                                    existingAdoption: adoption,
                                  ),
                                ),
                              );
                              if (result == true) _loadAdoptions();
                            } else if (value == 'delete') {
                              _confirmDelete(adoption['id']);
                            } else if (value == 'toggle_status') {
                              final newStatus = isAdopted
                                  ? 'available'
                                  : 'adopted';
                              await _updateStatus(adoption['id'], newStatus);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'toggle_status',
                              child: Text(
                                isAdopted
                                    ? 'Mark as Available'
                                    : 'Mark as Adopted',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit details'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adoption['pet_name'] ?? 'Unknown',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          adoption['location'] ?? 'Unknown',
                          style: TextStyle(
                            color: theme.textTheme.bodySmall?.color,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isAdopted
                          ? (isDark ? Colors.grey[800] : Colors.grey[300])
                          : Colors.teal.withAlpha(isDark ? 51 : 26),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      adoption['breed'] ?? '',
                      style: TextStyle(
                        color: isAdopted
                            ? (isDark ? Colors.grey[400] : Colors.grey[700])
                            : Colors.teal,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await AdoptionService.updateStatus(adoptionId: id, status: status);
      _loadAdoptions(); // Refresh to update UI
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _confirmDelete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: const Text(
          'Are you sure you want to remove this pet listing?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await AdoptionService.deleteAdoption(id);
        _loadAdoptions();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  void _showPetDetails(Map<String, dynamic> adoption) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ownerName = adoption['users']?['name'] ?? 'Anonymous';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: adoption['image_url'] != null
                      ? Image.network(
                          adoption['image_url'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: isDark ? Colors.grey[800] : Colors.grey[300],
                            child: Center(
                              child: Icon(
                                Icons.pets,
                                size: 80,
                                color: isDark ? Colors.grey[600] : Colors.grey,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          color: isDark ? Colors.grey[800] : Colors.grey[300],
                          child: Center(
                            child: Icon(
                              Icons.pets,
                              size: 80,
                              color: isDark ? Colors.grey[600] : Colors.grey,
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              adoption['pet_name'] ?? 'Unknown',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withAlpha(isDark ? 51 : 30),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              adoption['age'] ?? 'N/A',
                              style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        adoption['breed'] ?? 'Unknown Breed',
                        style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'About',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        adoption['description'] ?? 'No description available.',
                        style: TextStyle(
                          color: theme.textTheme.bodyMedium?.color,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.teal.withAlpha(
                              isDark ? 51 : 26,
                            ),
                            child: const Icon(Icons.person, color: Colors.teal),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ownerName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.titleLarge?.color,
                                  ),
                                ),
                                Text(
                                  adoption['location'] ?? 'Unknown Location',
                                  style: TextStyle(
                                    color: theme.textTheme.bodySmall?.color,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              final ownerId = adoption['user_id'] as String?;
                              final messenger = ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(context);
                              navigator.pop();
                              if (ownerId == null ||
                                  ownerId == _currentUserId) {
                                messenger.showSnackBar(const SnackBar(
                                    content:
                                        Text("You can't message yourself.")));
                                return;
                              }
                              navigator.push(
                                MaterialPageRoute(
                                  builder: (_) => ChatDetailScreen(
                                    otherUserId: ownerId,
                                    otherName: ownerName.toString(),
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            icon: const Icon(
                              Icons.message,
                              color: Colors.white,
                              size: 18,
                            ),
                            label: const Text(
                              'Contact',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
