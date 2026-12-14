import '../data/data_laporan.dart';
import '../data/data_pengguna.dart';

/// Antarmuka operasi data LaporKampus.
///
/// Ada dua pelaksana: `LayananFirestore` untuk aplikasi sungguhan dan
/// `LayananMemori` untuk widget test. Pemisahan ini yang membuat pengujian
/// tidak perlu menghubungi Firestore (materi Minggu 10: "inject
/// LayananMemori()" saat test gagal).
///
/// Berkas ini **hanya berisi kontrak**. Aturan bisnisnya ada di
/// `lib/domain/aturan_laporan.dart` dan `lib/domain/aturan_keputusan.dart`,
/// supaya halaman dan pelaksana sama-sama memakai aturan yang sama tanpa
/// ikut menyeret definisi antarmuka.
///
/// Sejak Minggu 15 kontrak ini juga memuat operasi khusus pengelola.
/// Halaman admin tidak memanggil Firestore sendiri: ia memakai method di
/// bawah, sehingga alur persetujuan bisa diuji dengan `LayananMemori`
/// persis seperti alur pemohon.
abstract class LayananData {
  /// Laporan milik [uid] saja, terbaru lebih dulu.
  Stream<List<Laporan>> streamLaporanSaya(String uid);

  /// Seluruh laporan dari semua pelapor, terbaru lebih dulu.
  ///
  /// Hanya dipakai layar pengelola. Izin bacanya sudah diberikan Security
  /// Rules kepada semua pengguna masuk, karena pemeriksaan laporan ganda
  /// memang perlu membaca lintas pengguna; penyaringannya dilakukan di sini
  /// lewat pemisahan halaman, bukan lewat aturan.
  Stream<List<Laporan>> streamSemuaLaporan();

  Future<void> tambahLaporan(Laporan laporan);

  Future<void> ubahLaporan({required String id, required Laporan data});

  Future<void> hapusLaporan(String id);

  /// Memutuskan satu laporan: Diproses, Selesai, atau Ditolak.
  ///
  /// [catatan] wajib berisi alasan bila [status] adalah Ditolak. Aturan itu
  /// diperiksa `pastikanKeputusanSah` di lapisan domain, bukan di sini.
  Future<void> putuskanLaporan({
    required String id,
    required String status,
    required String catatan,
    required String olehUid,
  });

  /// Daftar ruang kampus. Koleksinya diisi sekali saat masih kosong.
  Future<List<Ruang>> ambilRuang();

  /// Menandai satu ruang sedang tersedia atau sedang diperbaiki.
  Future<void> simpanKetersediaanRuang({
    required String idRuang,
    required bool tersedia,
  });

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

  /// Profil lengkap beserta perannya.
  ///
  /// Dipakai `GerbangPeran` untuk memilih antarmuka. Berupa stream supaya
  /// perubahan peran di Firebase Console langsung berpindah tampilan tanpa
  /// pengguna perlu keluar-masuk — dan supaya akun yang baru saja dibuat
  /// tidak sempat melihat layar kosong sambil menunggu satu kali baca.
  ///
  /// Bernilai null bila dokumen `users/{uid}` belum ada. Pemanggil
  /// memperlakukannya sebagai pemohon, bukan sebagai galat.
  Stream<Pengguna?> streamPenggunaAktif(String uid);
}
