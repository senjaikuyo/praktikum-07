import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';

enum BiometricOutcome {
  authenticated,
  failed,
  unavailable,
}

class NativeFeatureService {
  final ImagePicker _picker = ImagePicker();
  final LocalAuthentication _localAuth = LocalAuthentication();

  /// 1. Fitur Native Kamera / Galeri dengan validasi runtime permission
  Future<File?> capturePhoto({bool fromCamera = true}) async {
    if (fromCamera) {
      final status = await Permission.camera.request();
      if (status.isPermanentlyDenied) {
        throw Exception(
          'Izin kamera ditolak permanen. Buka Pengaturan Aplikasi untuk mengizinkan.',
        );
      }
      if (!status.isGranted) {
        throw Exception('Izin akses kamera ditolak oleh pengguna.');
      }
    }

    final XFile? pickedFile = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 80,
    );

    if (pickedFile == null) return null;
    return File(pickedFile.path);
  }

  /// 2. Fitur Native Geolocation (GPS) dengan validasi layanan & permission lengkap
  Future<Position> getCurrentCoordinates() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Layanan GPS pada perangkat nonaktif. Silakan aktifkan GPS terlebih dahulu.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin akses lokasi ditolak oleh pengguna.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengizinkan.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// 3. Fitur Native Biometric App Lock (sidik jari / FaceID / PIN) dengan fallback aman
  Future<BiometricOutcome> authenticateBiometric() async {
    try {
      final bool isSupported = await _localAuth.isDeviceSupported();
      if (!isSupported) {
        return BiometricOutcome.unavailable;
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Verifikasi identitas untuk membuka sesi aplikasi',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      return didAuthenticate
          ? BiometricOutcome.authenticated
          : BiometricOutcome.failed;
    } on LocalAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('[BIOMETRIC] LocalAuthException: ${e.code}');
      }
      if (e.code == LocalAuthExceptionCode.noCredentialsSet ||
          e.code == LocalAuthExceptionCode.noBiometricsEnrolled ||
          e.code == LocalAuthExceptionCode.noBiometricHardware) {
        return BiometricOutcome.unavailable;
      }
      return BiometricOutcome.failed;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[BIOMETRIC] Fallback karena error perangkat: $e');
      }
      return BiometricOutcome.unavailable;
    }
  }
}
