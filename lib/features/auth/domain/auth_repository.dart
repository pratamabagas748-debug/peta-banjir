import 'auth_user.dart';

/// Kontrak repository autentikasi agar mudah diganti (Firebase / Supabase).
abstract class AuthRepository {
  Stream<AuthUser?> watchAuthState();

  AuthUser? get currentUser;

  Future<AuthUser> signInAnonymously();

  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> linkEmailAccount({
    required String email,
    required String password,
  });

  Future<void> signOut();
}
