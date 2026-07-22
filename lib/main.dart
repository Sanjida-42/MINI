import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mini/screens/notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login.dart';
import 'screens/signup.dart';
import 'screens/home.dart';
import 'screens/forum.dart';
import 'screens/add_post.dart';
import 'screens/vet_locator.dart';
import 'screens/disease.dart';
import 'screens/article_details.dart';
import 'screens/profile.dart';
import 'screens/onboarding.dart';
import 'screens/adoption/adoption_list.dart';
import 'screens/adoption/add_adoption.dart';
import 'screens/chat/chat_screens.dart';
import 'screens/settings.dart';
import 'screens/auth_gate.dart';
import 'screens/change_password.dart';
import 'services/supabase_service.dart';
import 'screens/privacy_policy.dart';
import 'services/theme_manager.dart';
import 'screens/add_article.dart';
import 'services/notification_service.dart';
import 'screens/health/health_home.dart';
import 'screens/emergency/emergency_home.dart';
import 'screens/events/events_calendar.dart';
import 'screens/ai/ai_assistant.dart';
import 'core/app_log.dart';

final themeManager = ThemeManager();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppBootstrap());
}

/// Runs the async startup work and keeps the user informed instead of
/// leaving them on a blank screen when initialization fails.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late Future<void> _startup;

  @override
  void initState() {
    super.initState();
    _startup = _initialize();
  }

  Future<void> _initialize() async {
    AppLog.d('App: Starting...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppLog.d('App: Firebase Initialized');
    await SupabaseService.initialize();
    AppLog.d('App: Supabase Initialized');
    await NotificationService.init();
    AppLog.d('App: Notifications Initialized');
  }

  void _retry() {
    setState(() {
      _startup = _initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _BootstrapShell(child: _StartupLoading());
        }
        if (snapshot.hasError) {
          AppLog.e(
            'App: Fatal error during startup',
            snapshot.error,
            snapshot.stackTrace,
          );
          return _BootstrapShell(
            child: _StartupError(error: snapshot.error, onRetry: _retry),
          );
        }
        return const MyApp();
      },
    );
  }
}

/// Minimal MaterialApp used before the themed app is available.
class _BootstrapShell extends StatelessWidget {
  const _BootstrapShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: Scaffold(body: SafeArea(child: Center(child: child))),
    );
  }
}

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Starting up...'),
      ],
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off,
            size: 56,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            "Couldn't start Mini Paw",
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Check your internet connection and try again.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          // Raw error text is debug-only so it never reaches a shipped build.
          if (kDebugMode && error != null) ...[
            const SizedBox(height: 16),
            Text(
              '$error',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeManager,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pet Care App',
          debugShowCheckedModeBanner: false,
          themeMode: themeManager.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            textTheme: GoogleFonts.poppinsTextTheme(),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
            ),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
            scaffoldBackgroundColor: const Color(0xFF121212),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E1E1E),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
          home: const AuthGate(),
          routes: {
            '/onboarding': (context) => const OnboardingScreen(),
            '/login': (context) => const LoginScreen(),
            '/signup': (context) => const SignupScreen(),
            '/home': (context) => const HomeScreen(),
            '/forum': (context) => const ForumScreen(),
            '/add_post': (context) => const AddPostScreen(),
            '/add_article': (context) => const AddArticleScreen(),
            '/vet_locator': (context) => const VetLocatorScreen(),
            '/disease': (context) => const DiseaseScreen(),
            '/health': (context) => const HealthHomeScreen(),
            '/emergency': (context) => const EmergencySafetyScreen(),
            '/events': (context) => const EventsCalendarScreen(),
            '/ai': (context) => const AiAssistantScreen(),
            '/article_details': (context) => const ArticleDetailsScreen(),
            '/profile': (context) => const ProfileScreen(),
            '/adoption': (context) => const AdoptionScreen(),
            '/add_adoption': (context) => const AddAdoptionScreen(),
            '/chat_list': (context) => const ChatListScreen(),
            '/notifications': (context) => const NotificationScreen(),
            '/settings': (context) => const SettingsScreen(),
            '/change_password': (context) => const ChangePasswordScreen(),
            '/privacy_policy': (context) => const PrivacyPolicyScreen(),
          },
        );
      },
    );
  }
}
