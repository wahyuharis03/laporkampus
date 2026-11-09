/// Menerjemahkan kode kesalahan Firebase Authentication menjadi kalimat
/// yang dipahami pengguna.
///
/// Tabel ini mengikuti materi Minggu 9 slide 19. Pesan untuk kredensial
/// sengaja disamakan: "Email atau password salah", bukan "email belum
/// terdaftar". Tujuannya agar orang lain tidak dapat menebak email mana
/// yang punya akun (email enumeration).
///
/// Project Firebase baru mengaktifkan perlindungan enumerasi, sehingga
/// `wrong-password` dan `user-not-found` jarang muncul lagi. Keduanya
/// tetap ditangani di sini untuk project lama.
String pesanDariKode(String? kode) {
  switch (kode) {
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'wrong-password':
    case 'user-not-found':
      return 'Email atau password salah';
    case 'invalid-email':
      return 'Format email belum benar';
    case 'email-already-in-use':
      return 'Email sudah terdaftar. Silakan masuk.';
    case 'weak-password':
      return 'Password terlalu lemah, minimal 6 karakter';
    case 'network-request-failed':
      return 'Tidak dapat terhubung. Periksa koneksi internet.';
    case 'operation-not-allowed':
      return 'Login email/password belum diaktifkan';
    case 'api-key-not-valid':
    case 'invalid-api-key':
      return 'Konfigurasi Firebase belum benar. Periksa apiKey di '
          'lib/firebase_options.dart.';
    case 'configuration-not-found':
      return 'Project Firebase belum menyiapkan Authentication. '
          'Aktifkan Email/Password di menu Sign-in method.';
    case 'unauthorized-domain':
      return 'Domain ini belum diizinkan di Firebase Console. '
          'Tambahkan di Authentication > Settings > Authorized domains.';
    case 'app-not-authorized':
    case 'invalid-app-id':
    case 'missing-app-id':
      return 'Konfigurasi aplikasi Firebase belum benar. '
          'Jalankan ulang flutterfire configure.';
    case 'internal-error':
      return 'Server Firebase sedang bermasalah. Coba lagi beberapa saat lagi.';
    case 'captcha-check-failed':
      return 'Verifikasi keamanan gagal. Muat ulang halaman lalu coba lagi.';
    case 'too-many-requests':
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
    case 'user-disabled':
      return 'Akun ini dinonaktifkan. Hubungi admin kampus.';
    default:
      return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}
