import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../repositories/auth_repository.dart';
import '../services/native_feature_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repo;
  final NativeFeatureService _nativeService;

  AuthCubit(this._repo, this._nativeService) : super(AuthInitial());

  /// Mengecek sesi tersimpan di Secure Storage (Auto-Login + Biometric App Lock)
  Future<void> checkSession() async {
    emit(AuthLoading());
    final user = await _repo.checkActiveSession();
    if (user == null) {
      emit(AuthUnauthenticated());
      return;
    }

    final outcome = await _nativeService.authenticateBiometric();
    switch (outcome) {
      case BiometricOutcome.authenticated:
        final tokenPreview = await _repo.getStoredTokenPreview();
        emit(
          AuthAuthenticated(
            username: user,
            tokenPreview: tokenPreview,
          ),
        );
      case BiometricOutcome.unavailable:
        // Fallback aman jika perangkat belum mengatur PIN/sidik jari
        final tokenPreview = await _repo.getStoredTokenPreview();
        emit(
          AuthAuthenticated(
            username: user,
            tokenPreview: tokenPreview,
            biometricFallbackUsed: true,
          ),
        );
      case BiometricOutcome.failed:
        emit(
          AuthBiometricLocked(
            username: user,
            errorMessage: 'Verifikasi biometrik dibatalkan atau gagal.',
          ),
        );
    }
  }

  /// Mencoba ulang verifikasi biometrik dari layar kunci
  Future<void> retryBiometricUnlock() async {
    final current = state;
    final username = current is AuthBiometricLocked
        ? current.username
        : await _repo.checkActiveSession();

    if (username == null) {
      emit(AuthUnauthenticated());
      return;
    }

    final outcome = await _nativeService.authenticateBiometric();
    switch (outcome) {
      case BiometricOutcome.authenticated:
        final tokenPreview = await _repo.getStoredTokenPreview();
        emit(
          AuthAuthenticated(
            username: username,
            tokenPreview: tokenPreview,
          ),
        );
      case BiometricOutcome.unavailable:
        final tokenPreview = await _repo.getStoredTokenPreview();
        emit(
          AuthAuthenticated(
            username: username,
            tokenPreview: tokenPreview,
            biometricFallbackUsed: true,
          ),
        );
      case BiometricOutcome.failed:
        emit(
          AuthBiometricLocked(
            username: username,
            errorMessage: 'Verifikasi gagal. Coba lagi untuk melanjutkan.',
          ),
        );
    }
  }

  Future<void> login(String username, String password) async {
    emit(AuthLoading());
    try {
      await _repo.login(username, password);
      final tokenPreview = await _repo.getStoredTokenPreview();
      emit(
        AuthAuthenticated(
          username: username.trim(),
          tokenPreview: tokenPreview,
        ),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) {
        emit(
          AuthUnauthenticated(
            message: 'Username atau password tidak sesuai.',
          ),
        );
      } else {
        emit(
          AuthUnauthenticated(
            message: 'Login gagal: Periksa kredensial atau koneksi internet.',
          ),
        );
      }
    } catch (_) {
      emit(
        AuthUnauthenticated(
          message: 'Login gagal: Periksa kredensial atau koneksi internet.',
        ),
      );
    }
  }

  Future<void> simulateSessionExpired() async {
    await _repo.simulateExpiredToken();
  }

  Future<void> logout({String? reason}) async {
    await _repo.logout();
    emit(AuthUnauthenticated(message: reason));
  }

  void handleSessionExpired() {
    emit(
      AuthUnauthenticated(
        message: 'Sesi berakhir. Silakan login kembali.',
      ),
    );
  }
}
