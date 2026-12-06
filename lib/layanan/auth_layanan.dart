/// Kontrak autentikasi LaporKampus.
///
/// Sebelumnya berkas ini berisi kelas statis `AuthLayanan` yang memanggil
/// `FirebaseAuth.instance` langsung. Akibatnya halaman terikat pada Firebase
/// dan alur masuk/keluar tidak bisa diuji: tidak ada cara mengganti pelaksana
/// dengan tiruan.
///
/// Sekarang bentuknya sama dengan `LayananData`: satu antarmuka, dua
/// pelaksana (`AuthFirebase` untuk aplikasi sungguhan, `AuthMemori` untuk
/// pengujian). Halaman hanya mengenal antarmuka ini, sehingga tipe Firebase
/// tidak lagi muncul di `lib/pages/`.
library;

/// Akhiran email yang dipakai untuk mengubah NIM menjadi email Firebase.
///
/// Firebase Authentication mewajibkan email, sedangkan LaporKampus memakai
/// NIM sejak UTS. Domain ini hanya jembatan; tidak ada surat yang dikirim
/// ke alamat tersebut karena verifikasi email tidak dipakai.
const String domainEmailKampus = 'laporkampus.app';

/// Mengubah identitas yang diketik pengguna menjadi email Firebase.
///
/// Kalau pengguna mengetik email (mengandung `@`), dipakai apa adanya.
/// Kalau mengetik NIM, akhiran [domainEmailKampus] ditambahkan.
/// Contoh: `23.01.55.0003` menjadi `23.01.55.0003@laporkampus.app`.
String emailDariIdentitas(String identitas) {
  final String bersih = identitas.trim().toLowerCase();
  if (bersih.contains('@')) {
    return bersih;
  }
  return '$bersih@$domainEmailKampus';
}

/// Nama sementara untuk dokumen `users/{uid}` saat nama asli tidak diketahui.
///
/// Saat mendaftar, nama lengkap diisi sendiri oleh pengguna. Saat masuk, nama
/// tidak ditanyakan lagi — jadi yang dipakai adalah nama tampilan akun, lalu
/// identitas yang diketik. Bagian domain email dibuang supaya sapaan Beranda
/// tidak berbunyi "Halo, wahyuudowo3@gmail.com".
String namaCadanganProfil({
  String? namaTampilan,
  String? identitas,
  String? email,
}) {
  final String tampilan = (namaTampilan ?? '').trim();
  if (tampilan.isNotEmpty) return tampilan;

  final String diketik = (identitas ?? '').trim();
  if (diketik.isNotEmpty) return _tanpaDomain(diketik);

  final String surat = (email ?? '').trim();
  if (surat.isNotEmpty) return _tanpaDomain(surat);

  return 'Pengguna';
}

String _tanpaDomain(String teks) {
  final int posisi = teks.indexOf('@');
  return posisi > 0 ? teks.substring(0, posisi) : teks;
}

/// Pengguna yang sedang masuk, dalam bentuk yang tidak bergantung Firebase.
///
/// Halaman hanya butuh [uid] untuk menyaring dokumen, dan dua kolom lain
/// untuk menyusun nama cadangan profil. Dengan kelas kecil ini,
/// `lib/pages/` tidak perlu mengimpor `firebase_auth` sama sekali.
class PenggunaAuth {
  const PenggunaAuth({
    required this.uid,
    this.namaTampilan,
    this.email,
  });

  final String uid;

  /// Nama pada akun Firebase (`displayName`). Boleh kosong.
  final String? namaTampilan;

  /// Email Firebase, mis. `23.01.55.0003@laporkampus.app`.
  final String? email;
}

/// Kegagalan autentikasi, diterjemahkan dari kode Firebase.
///
/// [kode] memakai penamaan Firebase (`wrong-password`,
/// `email-already-in-use`, dan seterusnya) karena `pesanDariKode` di
/// `layanan/pesan_galat.dart` sudah memetakan kode itu menjadi kalimat
/// Indonesia. Yang dihilangkan hanyalah ketergantungan pada tipe
/// `FirebaseAuthException`, bukan isi kodenya.
class GalatAuth implements Exception {
  const GalatAuth(this.kode);

  final String? kode;

  @override
  String toString() => 'GalatAuth($kode)';
}

/// Antarmuka autentikasi.
///
/// Sengaja memakai [PenggunaAuth], bukan `User` milik Firebase: kalau
/// halaman menerima `User`, ia ikut bergantung pada paket Firebase dan
/// pengujian tidak bisa memalsukannya.
abstract class AuthLayanan {
  /// Stream status login. Dibaca `CekStatusLogin` lewat StreamBuilder.
  Stream<PenggunaAuth?> get statusLogin;

  /// Pengguna yang sedang masuk, atau null bila belum.
  PenggunaAuth? get penggunaAktif;

  /// Masuk dengan NIM atau email. Melempar [GalatAuth] bila gagal.
  Future<void> masuk({required String identitas, required String password});

  /// Mendaftar sekaligus langsung masuk; Firebase menangani keduanya.
  Future<void> daftar({required String identitas, required String password});

  /// Keluar. Memicu [statusLogin] mengirim null, sehingga `CekStatusLogin`
  /// mengembalikan pengguna ke halaman masuk.
  Future<void> keluar();
}
