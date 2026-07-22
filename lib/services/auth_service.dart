import 'package:firebase_auth/firebase_auth.dart';
import '../models/auth_result.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'user_service.dart';
import '../core/app_log.dart';

/// Service class for handling Firebase Authentication operations
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get the current user
  User? get currentUser => _auth.currentUser;

  /// Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign up with email and password
  Future<AuthResult> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    AppLog.d('AuthService: Signing up user: ${AppLog.redact(email)}');
    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      AppLog.d(
        'AuthService: Firebase signup successful: ${userCredential.user?.uid}',
      );

      // Sign in anonymously to Supabase to satisfying RLS
      try {
        await Supabase.instance.client.auth.signInAnonymously();
      } catch (e) {
        AppLog.e('Failed to sign in anonymously to Supabase: $e');
      }

      // Update display name if provided
      if (displayName != null && displayName.isNotEmpty) {
        await userCredential.user?.updateDisplayName(displayName);
      }

      // Create user profile in Supabase
      try {
        await UserService.createProfile(
          userId: userCredential.user!.uid,
          name: displayName ?? 'User',
          email: email.trim(),
        );
      } catch (e) {
        // Log error but don't fail signup - profile can be created later
        AppLog.e('Failed to create Supabase profile: $e');
      }

      return AuthResult.success(userCredential.user!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return AuthResult.failure(
        'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Sign in with email and password
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    AppLog.d('AuthService: Signing in user: ${AppLog.redact(email)}');
    try {
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      AppLog.d(
        'AuthService: Firebase signin successful: ${userCredential.user?.uid}',
      );

      // Sign in anonymously to Supabase to satisfying RLS
      try {
        await Supabase.instance.client.auth.signInAnonymously();
      } catch (e) {
        AppLog.e('Failed to sign in anonymously to Supabase: $e');
      }

      // Ensure user profile exists in Supabase (syncs Firebase user with Supabase public.users)
      try {
        await UserService.ensureProfile(
          userId: userCredential.user!.uid,
          email: email.trim(),
          name: userCredential.user!.displayName,
        );
      } catch (e) {
        AppLog.e('AuthService: Failed to ensure Supabase profile: $e');
      }

      return AuthResult.success(userCredential.user!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return AuthResult.failure(
        'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Sign out the current user
  Future<void> signOut() async {
    AppLog.d('AuthService: Signing out...');
    await _auth.signOut();
    await Supabase.instance.client.auth.signOut();
    AppLog.d('AuthService: Signed out successfully');
  }

  /// Change password for the current user
  /// Requires old password for re-authentication
  Future<AuthResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return AuthResult.failure('No user is currently signed in.');
      }

      // Re-authenticate user with old password
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_getErrorMessage(e.code));
    } catch (e) {
      return AuthResult.failure(
        'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Get user-friendly error messages from Firebase error codes
  String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'email-already-in-use':
        return 'This email is already registered. Please sign in instead.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled. Please contact support.';
      case 'weak-password':
        return 'The password is too weak. Please use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'user-not-found':
        return 'No account found with this email. Please sign up first.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'The credentials provided are invalid. Please check and try again.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'requires-recent-login':
        return 'Please log in again to perform this action.';
      default:
        return 'An error occurred: $errorCode. Please try again.';
    }
  }
}
