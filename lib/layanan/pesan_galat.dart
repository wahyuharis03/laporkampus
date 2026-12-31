import '../domain/aturan_laporan.dart';

/// Menerjemahkan kegagalan operasi data menjadi kalimat yang dipahami
/// pengguna.
///
/// [OperasiDitolakException] sudah berisi pesan siap tampil. Sisanya berasal
/// dari Firestore, dan tiga gejala di bawah ini yang paling sering muncul
/// saat praktik (materi Minggu 11 slide 19).
String pesanDariGalat(Object galat) {
  if (galat is OperasiDitolakException) {
    return galat.pesan;
  }

  final String teks = galat.toString();

  // Kasus yang paling membingungkan: Firestore belum pernah dibuat. Server
  // menjawab 403 SERVICE_DISABLED, dan SDK menganggapnya gangguan sementara
  // sehingga mencoba ulang tanpa henti. Tanpa pemetaan ini, gejalanya cuma
  // layar berputar tanpa pesan.
  if (teks.contains('SERVICE_DISABLED') ||
      teks.contains('has not been used in project')) {
    return 'Cloud Firestore belum dibuat di project ini. Buka Firebase '
        'Console > Firestore Database > Create database, lalu Publish isi '
        'firestore.rules.';
  }
  // Kata "kepemilikan" dulu dipakai di sini dan itu menyesatkan: admin yang
  // ditolak server mendapat kalimat yang sama, padahal ia bukan pemilik
  // laporan dan justru berhak memutuskan. Sejak multi-role ada tiga sebab
  // yang bisa menghasilkan kode ini, dan semuanya disebut supaya pengguna
  // tidak menebak ke arah yang salah.
  if (teks.contains('permission-denied')) {
    return 'Ditolak server. Security Rules belum di-Publish, laporan ini '
        'bukan milik Anda, atau akun ini belum terbaca sebagai admin.';
  }
  if (teks.contains('failed-precondition')) {
    return 'Permintaan ini butuh indeks Firestore. Buka tautan pada log '
        'untuk membuatnya sekali saja.';
  }
  if (teks.contains('unavailable') || teks.contains('network-request')) {
    return 'Tidak dapat terhubung ke Firestore. Periksa koneksi internet.';
  }
  if (teks.contains('not-found')) {
    return 'Dokumen sudah tidak ada. Mungkin dihapus dari perangkat lain.';
  }
  return 'Terjadi kesalahan. Silakan coba lagi.';
}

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
