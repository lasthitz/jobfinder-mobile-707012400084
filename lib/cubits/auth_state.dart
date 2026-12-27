import '../models/user.dart';

class AuthState {
  final User? user;
  final bool isLoading;
  final bool isChecking;
  final String? message;
  final bool isError;
  final int? statusCode;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.isChecking = false,
    this.message,
    this.isError = false,
    this.statusCode,
  });

  bool get isLoggedIn => user != null;
}
