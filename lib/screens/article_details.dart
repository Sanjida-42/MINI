// ignore_for_file: prefer_null_aware_operators

import 'package:flutter/material.dart';

class ArticleDetailsScreen extends StatelessWidget {
  const ArticleDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Article data is passed from HomeFeed as a Supabase row map
    final Map<String, dynamic> args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ??
        {};

    final String title = (args['title'] ?? 'Article').toString();
    final String category = (args['category'] ?? 'General').toString();
    final String? imageUrl = args['image_url'] != null
        ? args['image_url'].toString()
        : null;
    final String content = (args['content'] ?? 'No content available.')
        .toString();

    String formattedDate = 'Recent';
    final createdAt = args['created_at'];
    if (createdAt is String) {
      try {
        final date = DateTime.parse(createdAt);
        formattedDate = '${date.day}/${date.month}/${date.year}';
      } catch (_) {}
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            floating: false,
            pinned: true,
            backgroundColor: isDark ? theme.colorScheme.surface : Colors.teal,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                category,
                style: const TextStyle(
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: Container(
                color: isDark ? Colors.grey[900] : Colors.grey[300],
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? Hero(
                        tag: 'article_$imageUrl',
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.image,
                            size: 100,
                            color: isDark ? Colors.grey[700] : Colors.white,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.image,
                        size: 100,
                        color: isDark ? Colors.grey[700] : Colors.white,
                      ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: isDark ? Colors.grey[400] : Colors.grey,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Divider(color: theme.dividerColor),
                  const SizedBox(height: 20),
                  Text(
                    content,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: 1.6,
                      color: theme.textTheme.bodyLarge?.color?.withValues(
                        alpha: 0.85,
                      ),
                    ),
                  ),
                  const SizedBox(height: 80), // Padding for bottom
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
