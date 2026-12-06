import 'package:firebase_auth/firebase_auth.dart';

import 'auth_layanan.dart';

/// Pelaksana [AuthLayanan] di atas Firebase Authentication.
///
/// Satu-satunya berkas di `lib/` yang boleh menyentuh `FirebaseAuth` untuk
/// keperluan login. Halaman tidak mengimpor ini; halaman menerima
/// [AuthLayanan] lewat `LingkupData`.
class AuthFirebase implements AuthLayanan {
  const AuthFirebase();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  Stream<PenggunaAuth?> get statusLogin =>
      _auth.authStateChanges().map(_kePengguna);

  @override
  PenggunaAuth? get penggunaAktif => _kePengguna(_auth.currentUser);

  @override
  Future<void> masuk({
    required String identitas,
    required String password,
  }) {
    return _jalankan(
      () => _auth.signInWithEmailAndPassword(
        email: emailDariIdentitas(identitas),
        password: password,
      ),
    );
  }

  @override
  Future<void> daftar({
    required String identitas,
    required String password,
  }) {
    return _jalankan(
      () => _auth.createUserWithEmailAndPassword(
        email: emailDariIdentitas(identitas),
        password: password,
      ),
    );
  }

  @override
  Future<void> keluar() => _auth.signOut();

  /// Menyeragamkan kegagalan Firebase menjadi [GalatAuth].
  ///
  /// Tanpa ini, `FirebaseAuthException` bocor sampai ke halaman dan
  /// memaksa `lib/pages/` mengimpor `firebase_auth`.
  Future<void> _jalankan(Future<UserCredential> Function() aksi) async {
    try {
      await aksi();
    } on FirebaseAuthException catch (e) {
      throw GalatAuth(e.code);
    }
  }

  PenggunaAuth? _kePengguna(User? user) {
    if (user == null) return null;
    return PenggunaAuth(
      uid: user.uid,
      namaTampilan: user.displayName,
      email: user.email,
    );
  }
}
