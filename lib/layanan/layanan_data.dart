import '../data/data_laporan.dart';

/// Antarmuka operasi data LaporKampus.
///
/// Ada dua pelaksana: `LayananFirestore` untuk aplikasi sungguhan dan
/// `LayananMemori` untuk widget test. Pemisahan ini yang membuat pengujian
/// tidak perlu menghubungi Firestore (materi Minggu 10: "inject
/// LayananMemori()" saat test gagal).
///
/// Berkas ini **hanya berisi kontrak**. Aturan bisnisnya ada di
/// `lib/domain/aturan_laporan.dart`, supaya halaman dan pelaksana sama-sama
/// memakai aturan yang sama tanpa ikut menyeret definisi antarmuka.
abstract class LayananData {
  /// Laporan milik [uid] saja, terbaru lebih dulu.
  Stream<List<Laporan>> streamLaporanSaya(String uid);

  Future<void> tambahLaporan(Laporan laporan);

  Future<void> ubahLaporan({required String id, required Laporan data});

  Future<void> hapusLaporan(String id);

  /// Daftar ruang kampus. Koleksinya diisi sekali saat masih kosong.
  Future<List<Ruang>> ambilRuang();

  /// Nama pengguna dari koleksi `users`.
  ///
  /// Berupa stream, bukan Future: saat mendaftar, penulisan profil dan
  /// perpindahan halaman berjalan bersamaan. Dengan stream, sapaan di
  /// Beranda ikut berubah begitu dokumennya selesai ditulis.
  Stream<String?> streamNamaPengguna(String uid);

  Future<void> simpanNamaPengguna({required String uid, required String nama});

  /// Nama pada dokumen `users/{uid}`, atau null bila dokumennya belum ada.
  ///
  /// Dipakai halaman login untuk memutuskan apakah profil perlu dibuat. Akun
  /// yang didaftarkan sebelum Minggu 10 belum punya dokumen `users`, dan tanpa
  /// pemeriksaan ini sapaan Beranda tetap "Selamat Datang!" meskipun pengguna
  /// keluar lalu masuk kembali.
  Future<String?> ambilNamaPengguna(String uid);
}
