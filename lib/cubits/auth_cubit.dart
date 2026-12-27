import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  AuthCubit(this.api) : super(const AuthState());

  Future<void> checkLogin() async {
    emit(const AuthState(isChecking: true));
    if (await api.getToken() == null) {
      emit(const AuthState());
      return;
    }
    final cached = await api.db.getSessionUser();
    emit(AuthState(user: cached));
    if (cached == null) return;
    try {
      final current = await api.getMe();
      if (state.user != cached || state.isLoading) return;
      await api.db.updateSessionUser(current);
      if (state.user == cached && !state.isLoading) {
        emit(AuthState(user: current));
      }
    } on ApiException catch (e) {
      if (state.user != cached || state.isLoading) return;
      if (e.statusCode == 401) {
        await expire();
      } else {
        emit(
          AuthState(
            user: cached,
            message: e.message,
            isError: true,
            statusCode: e.statusCode,
          ),
        );
      }
    }
  }

  Future<void> expire() async {
    if (state.user == null || state.isLoading) return;
    emit(const AuthState(isChecking: true));
    await api.removeToken();
    emit(
      const AuthState(
        message: 'Sesi login habis, silakan login ulang',
        isError: true,
        statusCode: 401,
      ),
    );
  }

  Future<bool> register(
    String name,
    String email,
    String password,
    String passwordConfirmation,
  ) async {
    emit(const AuthState(isLoading: true));
    try {
      await api.register(name, email, password, passwordConfirmation);
      emit(
        const AuthState(
          message: 'Registrasi berhasil, silakan login',
          statusCode: 201,
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(
        AuthState(message: e.message, isError: true, statusCode: e.statusCode),
      );
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      final user = await api.login(email, password);
      emit(
        AuthState(
          user: user,
          message: 'Login berhasil. Halo, ${user.name}!',
          statusCode: 200,
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(
        AuthState(message: e.message, isError: true, statusCode: e.statusCode),
      );
      return false;
    }
  }

  Future<void> logout() async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      await api.logout();
      emit(const AuthState(message: 'Logout berhasil', statusCode: 200));
    } on ApiException catch (e) {
      emit(
        AuthState(
          message: 'Sesi lokal dihapus. ${e.message}',
          isError: true,
          statusCode: e.statusCode,
        ),
      );
    }
  }
}
