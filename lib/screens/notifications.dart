import 'package:flutter/material.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (context, index) =>
            Divider(color: theme.dividerColor),
        itemBuilder: (context, index) {
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.teal.withAlpha(isDark ? 51 : 26),
              child: const Icon(Icons.notifications, color: Colors.teal),
            ),
            title: Text(
              'Notification Title ${index + 1}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),
            subtitle: Text(
              'This is the detail for notification ${index + 1}. Something important happened!',
              style: TextStyle(color: theme.textTheme.bodyMedium?.color),
            ),
            trailing: Text(
              '${index + 2}m ago',
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey,
                fontSize: 12,
              ),
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notification marked as read')),
              );
            },
          );
        },
      ),
    );
  }
}
