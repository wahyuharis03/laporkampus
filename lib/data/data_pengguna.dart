/// Model pengguna dan perannya.
///
/// Sejak Minggu 15 aplikasi punya dua peran: **pemohon** yang mengirim
/// laporan, dan **admin** yang memutuskan laporan. Satu dokumen
/// `users/{uid}` menyimpan keduanya, dibedakan oleh field `peran`.
///
/// Peran **tidak** dipilih pengguna saat mendaftar. Kalau bisa dipilih,
/// siapa pun cukup mengubah satu dropdown untuk menjadi admin — celah
/// *privilege escalation* yang disebut materi Minggu 15 slide 6. Karena itu
/// pendaftaran selalu menghasilkan [peranPemohon], dan penetapan admin
/// dilakukan sadar lewat Firebase Console.
library;

/// Peran bawaan setiap akun baru.
const String peranPemohon = 'pemohon';

/// Peran pengelola. Hanya ditetapkan lewat Firebase Console.
const String peranAdmin = 'admin';

/// Daftar peran yang dikenal aplikasi.
const List<String> daftarPeran = <String>[peranPemohon, peranAdmin];

/// Profil satu pengguna.
///
/// [nama] boleh kosong untuk akun yang dokumennya belum lengkap; layar
/// pemanggil yang memutuskan bagaimana menampilkannya.
class Pengguna {
  const Pengguna({
    required this.uid,
    this.nama = '',
    this.peran = peranPemohon,
  });

  final String uid;
  final String nama;
  final String peran;

  /// Satu-satunya tempat yang boleh menjawab "apakah ia admin".
  ///
  /// Dibuat sebagai getter, bukan pemeriksaan `peran == 'admin'` yang
  /// ditulis ulang di banyak halaman, supaya aturan ini hanya punya satu
  /// bentuk. Nilai peran yang tidak dikenal (mis. salah ketik di Console)
  /// diperlakukan sebagai pemohon — bukan sebagai admin.
  bool get adalahAdmin => peran == peranAdmin;

  Map<String, dynamic> kePeta() {
    return <String, dynamic>{
      'nama': nama,
      'peran': peran,
    };
  }

  factory Pengguna.dariPeta(String uid, Map<String, dynamic> peta) {
    return Pengguna(
      uid: uid,
      nama: ((peta['nama'] as String?) ?? '').trim(),
      // Dokumen lama (dibuat sebelum Minggu 15) belum punya field peran.
      // Membacanya sebagai pemohon membuat akun lama tetap bisa masuk
      // tanpa perlu migrasi data.
      peran: (peta['peran'] as String?) ?? peranPemohon,
    );
  }
}
