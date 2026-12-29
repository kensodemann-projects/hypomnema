import 'package:hypomnema/features/auth/data/auth_service.dart';

/// Auth fake for widget tests that only need [TestAppServices] to build.
class UnusedAuthService implements AuthService {
  const UnusedAuthService();

  @override
  Stream<bool> get signedIn => const Stream<bool>.empty();

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {}
}
