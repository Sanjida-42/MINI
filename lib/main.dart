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

final themeManager = ThemeManager();

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    print('App: Starting...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('App: Firebase Initialized');
    await SupabaseService.initialize();
    print('App: Supabase Initialized');
    runApp(const MyApp());
  } catch (e, stack) {
    print('App: Fatal Error during startup: $e');
    print(stack);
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
            '/article_details': (context) => const ArticleDetailsScreen(),
            '/profile': (context) => const ProfileScreen(),
            '/adoption': (context) => const AdoptionScreen(),
            '/add_adoption': (context) => const AddAdoptionScreen(),
            '/chat_list': (context) => const ChatListScreen(),
            '/chat_detail': (context) => const ChatDetailScreen(),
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
