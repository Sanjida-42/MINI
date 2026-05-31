import 'package:flutter/material.dart';
import '../services/auth_service.dart';

import '../main.dart'; // To access global themeManager

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authService = AuthService();
  bool _notifications = true;
  bool _emailUpdates = true;
  bool _locationAccess = true;

  Future<void> _handleLogout() async {
    // Show confirmation dialog
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      // Sign out from Firebase
      await _authService.signOut();

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logged out successfully'),
          backgroundColor: Colors.teal,
        ),
      );

      // Navigate to login and clear navigation stack
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Settings'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('General'),
          ListenableBuilder(
            listenable: themeManager,
            builder: (context, _) {
              return _buildSwitchTile(
                'Dark Mode',
                'Enable dark theme',
                themeManager.isDarkMode,
                (val) => themeManager.toggleTheme(val),
              );
            },
          ),
          _buildSwitchTile(
            'Notifications',
            'Enable push notifications',
            _notifications,
            (val) {
              setState(() => _notifications = val);
            },
          ),
          _buildSwitchTile(
            'Email Updates',
            'Receive weekly newsletters',
            _emailUpdates,
            (val) {
              setState(() => _emailUpdates = val);
            },
          ),
          Divider(height: 30, color: theme.dividerColor),
          _buildSectionHeader('Privacy & Security'),
          _buildSwitchTile(
            'Location Access',
            'Allow app to use location',
            _locationAccess,
            (val) {
              setState(() => _locationAccess = val);
            },
          ),
          ListTile(
            title: Text(
              'Change Password',
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.iconTheme.color,
            ),
            onTap: () {
              Navigator.pushNamed(context, '/change_password');
            },
          ),
          ListTile(
            title: Text(
              'Privacy Policy',
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.iconTheme.color,
            ),
            onTap: () {
              Navigator.pushNamed(context, '/privacy_policy');
            },
          ),
          Divider(height: 30, color: theme.dividerColor),
          ListTile(
            title: const Text('Log Out', style: TextStyle(color: Colors.red)),
            leading: const Icon(Icons.logout, color: Colors.red),
            onTap: _handleLogout,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.teal,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SwitchListTile(
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: theme.textTheme.bodyLarge?.color,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey),
      ),
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.teal,
    );
  }
}
