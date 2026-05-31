import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader("Privacy Policy for MINI"),
            _buildTimestamp("Last Updated: January 1, 2026"),
            _buildSection(
              "Introduction",
              "Welcome to MINI . Your privacy is important to us. This Privacy Policy explains how we collect, use, and protect your information when you use our pet care platform.",
            ),
            _buildSection(
              "1. Information We Collect",
              "• Personal Information: Name, email address, and profile details provided during registration.\n"
                  "• Pet Details: Information about your pets, including health records and photos.\n"
                  "• Location Data: We use your location to find nearby veterinary clinics and pet services.\n"
                  "• Usage Data: Information on how you interact with our forum and marketplace.",
            ),
            _buildSection(
              "2. How We Use Your Information",
              "• To provide and maintain our service.\n"
                  "• To notify you about changes to our app.\n"
                  "• To allow you to participate in interactive features like the forum and chat.\n"
                  "• To facilitate pet adoptions and veterinary services.",
            ),
            _buildSection(
              "3. Data Sharing",
              "We do not sell your personal data. We may share information with veterinary clinics you contact or potential adopters in our marketplace to facilitate services.",
            ),
            _buildSection(
              "4. Security",
              "We implement industry-standard security measures to protect your data. However, no method of transmission over the internet is 100% secure.",
            ),
            _buildSection(
              "5. Your Rights",
              "You have the right to access, update, or delete your personal information at any time through your profile settings.",
            ),
            _buildSection(
              "Contact Us",
              "If you have any questions about this Privacy Policy, please contact us at support@mini.pet",
            ),
            const SizedBox(height: 30),
            Center(
              child: Text(
                "© 2026 MINI Pet Care Hub",
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.teal,
        ),
      ),
    );
  }

  Widget _buildTimestamp(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 25),
      child: Text(
        text,
        style: const TextStyle(color: Colors.grey, fontSize: 13),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
