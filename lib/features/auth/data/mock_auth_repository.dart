import 'dart:async';

import '../../../core/errors/app_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Implementasi mock [AuthRepository] untuk mode demo/lokal tanpa Firebase.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({AuthUser? initialUser})
      : _currentUser = initialUser ??
            const AuthUser(
              uid: 'demo-warga-001',
              isAnonymous: true,
              displayName: 'Warga Demo',
            );

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> watchAuthState() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signInAnonymously() async {
    _currentUser ??= const AuthUser(
      uid: 'demo-warga-001',
      isAnonymous: true,
      displayName: 'Warga Demo',
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw const AuthFailure(
        'Masukkan email valid dan kata sandi minimal 6 karakter.',
      );
    }
    _currentUser = AuthUser(
      uid: 'demo-${email.hashCode.abs()}',
      isAnonymous: false,
      email: email.trim(),
      displayName: email.split('@').first,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) =>
      signInWithEmail(email: email, password: password);

  @override
  Future<AuthUser> linkEmailAccount({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw const AuthFailure(
        'Masukkan email valid dan kata sandi minimal 6 karakter.',
      );
    }
    _currentUser = AuthUser(
      uid: _currentUser?.uid ?? 'demo-warga-001',
      isAnonymous: false,
      email: email.trim(),
      displayName: email.split('@').first,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}
