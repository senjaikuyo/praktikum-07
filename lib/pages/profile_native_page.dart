import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../cubits/auth_cubit.dart';
import '../services/native_feature_service.dart';

class ProfileNativePage extends StatefulWidget {
  final String username;
  final String? tokenPreview;
  final bool biometricFallbackUsed;
  final NativeFeatureService nativeService;

  const ProfileNativePage({
    super.key,
    required this.username,
    required this.nativeService,
    this.tokenPreview,
    this.biometricFallbackUsed = false,
  });

  @override
  State<ProfileNativePage> createState() => _ProfileNativePageState();
}

class _ProfileNativePageState extends State<ProfileNativePage> {
  File? _capturedPhoto;
  String? _photoError;
  bool _isCapturingPhoto = false;

  Position? _currentPosition;
  DateTime? _locationCapturedAt;
  String? _locationError;
  bool _isFetchingLocation = false;

  bool _isSimulatingExpired = false;

  Future<void> _pickPhoto({required bool fromCamera}) async {
    setState(() {
      _isCapturingPhoto = true;
      _photoError = null;
    });
    try {
      final file = await widget.nativeService.capturePhoto(
        fromCamera: fromCamera,
      );
      if (!mounted) return;
      if (file != null) {
        setState(() {
          _capturedPhoto = file;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _photoError = _cleanError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCapturingPhoto = false;
        });
      }
    }
  }

  Future<void> _fetchLocation() async {
    setState(() {
      _isFetchingLocation = true;
      _locationError = null;
    });
    try {
      final pos = await widget.nativeService.getCurrentCoordinates();
      if (!mounted) return;
      setState(() {
        _currentPosition = pos;
        _locationCapturedAt = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = _cleanError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingLocation = false;
        });
      }
    }
  }

  Future<void> _simulateExpired() async {
    setState(() => _isSimulatingExpired = true);
    try {
      await context.read<AuthCubit>().simulateSessionExpired();
    } finally {
      if (mounted) {
        setState(() => _isSimulatingExpired = false);
      }
    }
  }

  void _confirmAttendance() {
    if (_capturedPhoto == null || _currentPosition == null) return;
    final pos = _currentPosition!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Verifikasi dicatat (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})',
        ),
        backgroundColor: const Color(0xFF1E293B),
      ),
    );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _capturedPhoto != null && _currentPosition != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Lapangan'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () {
              context.read<AuthCubit>().logout(reason: 'Anda telah keluar.');
            },
            icon: const Icon(Icons.logout, size: 20),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'Sesi & Keamanan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _InfoRow(label: 'Pengguna', value: widget.username),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Token JWT',
                  value: widget.tokenPreview ?? 'Tersimpan terenkripsi',
                  monospace: true,
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Biometric Lock',
                  value: widget.biometricFallbackUsed
                      ? 'Fallback aktif (perangkat belum set kunci)'
                      : 'Aktif saat auto-login',
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _isSimulatingExpired ? null : _simulateExpired,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB91C1C),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                  ),
                  child: _isSimulatingExpired
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simulasi Token Expired (401)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Foto Bukti Lapangan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _capturedPhoto != null
                      ? Image.file(
                          _capturedPhoto!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        )
                      : const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.photo_camera_outlined,
                                size: 32,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada foto bukti',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                if (_photoError != null) ...[
                  const SizedBox(height: 12),
                  _ErrorBanner(
                    message: _photoError!,
                    showSettingsAction: _photoError!.contains('permanen'),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _isCapturingPhoto
                            ? null
                            : () => _pickPhoto(fromCamera: true),
                        child: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isCapturingPhoto
                            ? null
                            : () => _pickPhoto(fromCamera: false),
                        child: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Koordinat Lokasi (GPS)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_currentPosition != null) ...[
                  _InfoRow(
                    label: 'Latitude',
                    value: _currentPosition!.latitude.toStringAsFixed(6),
                    monospace: true,
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    label: 'Longitude',
                    value: _currentPosition!.longitude.toStringAsFixed(6),
                    monospace: true,
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    label: 'Akurasi',
                    value: '${_currentPosition!.accuracy.toStringAsFixed(1)} m',
                  ),
                  if (_locationCapturedAt != null) ...[
                    const Divider(height: 20),
                    _InfoRow(
                      label: 'Waktu Rekam',
                      value: _formatTime(_locationCapturedAt!),
                    ),
                  ],
                ] else
                  const Text(
                    'Koordinat GPS belum diambil.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                if (_locationError != null) ...[
                  const SizedBox(height: 12),
                  _ErrorBanner(
                    message: _locationError!,
                    showSettingsAction: _locationError!.contains('permanen'),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _isFetchingLocation ? null : _fetchLocation,
                  child: _isFetchingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Ambil Koordinat GPS'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: canSubmit ? _confirmAttendance : null,
              child: const Text('Catat Verifikasi Lapangan'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool monospace;

  const _InfoRow({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF0F172A),
              fontFamily: monospace ? 'monospace' : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final bool showSettingsAction;

  const _ErrorBanner({
    required this.message,
    this.showSettingsAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFFECACA)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFFB91C1C),
            ),
          ),
          if (showSettingsAction) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: openAppSettings,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Buka Pengaturan Aplikasi'),
            ),
          ],
        ],
      ),
    );
  }
}
