import 'package:firebase_auth/firebase_auth.dart';

/// Represents the result of an authentication operation
class AuthResult {
  final bool success;
  final String? errorMessage;
  final User? user;

  AuthResult({required this.success, this.errorMessage, this.user});

  /// Factory constructor for successful authentication
  factory AuthResult.success(User user) {
    return AuthResult(success: true, user: user);
  }

  /// Factory constructor for failed authentication
  factory AuthResult.failure(String errorMessage) {
    return AuthResult(success: false, errorMessage: errorMessage);
  }
}
