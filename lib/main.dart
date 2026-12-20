import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/dio_client.dart';
import 'core/secure_storage_service.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'pages/biometric_lock_page.dart';
import 'pages/login_page.dart';
import 'pages/profile_native_page.dart';
import 'repositories/auth_repository.dart';
import 'services/native_feature_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  final storageService = SecureStorageService();
  final nativeService = NativeFeatureService();

  late AuthCubit authCubit;
  final dioClient = DioClient(
    storageService: storageService,
    onSessionExpired: () => authCubit.handleSessionExpired(),
  );
  final authRepository = AuthRepository(dioClient.dio, storageService);
  authCubit = AuthCubit(authRepository, nativeService)..checkSession();

  runApp(
    BlocProvider<AuthCubit>.value(
      value: authCubit,
      child: PresensiLapanganApp(nativeService: nativeService),
    ),
  );
}

class PresensiLapanganApp extends StatelessWidget {
  final NativeFeatureService nativeService;

  const PresensiLapanganApp({
    super.key,
    required this.nativeService,
  });

  @override
  Widget build(BuildContext context) {
    const primarySlate = Color(0xFF1E293B);
    const backgroundSlate = Color(0xFFF8FAFC);
    const borderSlate = Color(0xFFCBD5E1);

    return MaterialApp(
      title: 'Presensi Lapangan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: backgroundSlate,
        colorScheme: const ColorScheme.light(
          primary: primarySlate,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Color(0xFF0F172A),
          error: Color(0xFFB91C1C),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: Border(
            bottom: BorderSide(color: Color(0xFFE2E8F0)),
          ),
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: borderSlate),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: borderSlate),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: primarySlate, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: primarySlate,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primarySlate,
            side: const BorderSide(color: borderSlate),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE2E8F0),
          thickness: 1,
        ),
      ),
      home: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          return switch (state) {
            AuthInitial() => const _SessionSplashView(),
            AuthLoading() => const _SessionSplashView(),
            AuthBiometricLocked(:final username, :final errorMessage) =>
              BiometricLockPage(
                username: username,
                errorMessage: errorMessage,
              ),
            AuthAuthenticated(
              :final username,
              :final tokenPreview,
              :final biometricFallbackUsed,
            ) =>
              ProfileNativePage(
                username: username,
                tokenPreview: tokenPreview,
                biometricFallbackUsed: biometricFallbackUsed,
                nativeService: nativeService,
              ),
            AuthUnauthenticated(:final message) => LoginPage(
                initialMessage: message,
              ),
          };
        },
      ),
    );
  }
}

class _SessionSplashView extends StatelessWidget {
  const _SessionSplashView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
    );
  }
}
