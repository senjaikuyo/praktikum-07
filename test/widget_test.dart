import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum07_auth_native/core/dio_client.dart';
import 'package:praktikum07_auth_native/core/secure_storage_service.dart';
import 'package:praktikum07_auth_native/cubits/auth_cubit.dart';
import 'package:praktikum07_auth_native/pages/login_page.dart';
import 'package:praktikum07_auth_native/repositories/auth_repository.dart';
import 'package:praktikum07_auth_native/services/native_feature_service.dart';

void main() {
  testWidgets('LoginPage memvalidasi input kosong', (tester) async {
    final storage = SecureStorageService();
    final dioClient = DioClient(
      storageService: storage,
      onSessionExpired: () {},
    );
    final repo = AuthRepository(dioClient.dio, storage);
    final cubit = AuthCubit(repo, NativeFeatureService());

    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: cubit,
        child: const MaterialApp(home: LoginPage()),
      ),
    );

    expect(find.text('Presensi Lapangan'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    await cubit.close();
  });
}
