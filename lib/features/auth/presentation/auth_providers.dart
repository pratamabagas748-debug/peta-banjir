import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/firebase_config_status.dart';
import '../data/firebase_auth_repository.dart';
import '../data/mock_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Menentukan apakah aplikasi berjalan dalam mode mock/demo.
/// Di-override di `main.dart` jika Firebase berhasil/gagal diinisialisasi.
final isMockBackendProvider = Provider<bool>((ref) {
  return AppConfig.forceMockBackend || !hasConfiguredFirebaseOptions();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final isMock = ref.watch(isMockBackendProvider);
  if (isMock) {
    return MockAuthRepository();
  }
  return FirebaseAuthRepository();
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.watchAuthState();
});

/// Memastikan pengguna selalu memiliki sesi (minimal anonim) saat darurat.
class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    final repo = ref.read(authRepositoryProvider);
    final existing = repo.currentUser;
    if (existing != null) return existing;
    return repo.signInAnonymously();
  }

  Future<void> ensureSignedIn() async {
    final repo = ref.read(authRepositoryProvider);
    if (repo.currentUser != null) {
      state = AsyncData(repo.currentUser);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => repo.signInAnonymously());
  }

  Future<void> signInWithEmail(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => repo.signInWithEmail(email: email, password: password),
    );
  }

  Future<void> registerWithEmail(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => repo.registerWithEmail(email: email, password: password),
    );
  }

  Future<void> linkEmailAccount(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => repo.linkEmailAccount(email: email, password: password),
    );
  }

  Future<void> signOutAndUseAnonymous() async {
    final repo = ref.read(authRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repo.signOut();
      return repo.signInAnonymously();
    });
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthUser?>(AuthController.new);
