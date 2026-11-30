import '../data/data_laporan.dart';

/// Kegagalan yang disebabkan aturan bisnis, bukan kerusakan teknis.
///
/// Dipisahkan dari error Firestore supaya lapisan tampilan bisa menampilkan
/// [pesan] apa adanya tanpa menerjemahkan kode teknis.
class OperasiDitolakException implements Exception {
  const OperasiDitolakException(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// Antarmuka operasi data LaporKampus.
///
/// Ada dua pelaksana: [LayananFirestore] untuk aplikasi sungguhan dan
/// [LayananMemori] untuk widget test. Pemisahan ini yang membuat pengujian
/// tidak perlu menghubungi Firestore (materi Minggu 10: "inject
/// LayananMemori()" saat test gagal).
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

/// Aturan bisnis ubah/hapus, ditulis sekali lalu dipakai kedua layanan.
///
/// Materi Minggu 11 slide 9: aturan yang sama ditulis di kode (agar pesan
/// galat jelas) dan di Security Rules (agar data aman). Fungsi ini adalah
/// wujud di kode.
void pastikanBolehDiubah({
  required Laporan laporan,
  required String uidAktif,
  required String aksi,
}) {
  if (laporan.pelaporUid != uidAktif) {
    throw OperasiDitolakException(
      'Laporan ini bukan milik Anda, tidak dapat $aksi.',
    );
  }
  if (!laporan.bisaDiubah) {
    throw OperasiDitolakException(
      'Laporan berstatus ${laporan.status} sudah diputuskan, '
      'tidak dapat $aksi.',
    );
  }
}

/// Menolak laporan ganda: ruang, kategori, dan tanggal yang sama.
///
/// Padanan "cek jadwal bentrok" pada contoh RoomBook. Laporan berstatus
/// Selesai tidak dihitung, karena kerusakan yang sudah ditangani boleh
/// dilaporkan lagi.
///
/// [abaikanId] wajib diisi saat mengubah. Tanpa itu, menyimpan laporan tanpa
/// mengganti apa pun akan ditolak oleh pemeriksaannya sendiri (materi
/// Minggu 11 slide 14).
void pastikanTidakDuplikat({
  required List<Laporan> semua,
  required Laporan calon,
  String? abaikanId,
}) {
  final String tanggalCalon = tanggalIso(calon.tanggal);
  final bool ada = semua.any((Laporan l) {
    if (l.id == abaikanId) return false;
    if (l.status == statusSelesai) return false;
    return l.ruangId == calon.ruangId &&
        l.kategori == calon.kategori &&
        tanggalIso(l.tanggal) == tanggalCalon;
  });

  if (ada) {
    throw OperasiDitolakException(
      'Sudah ada laporan ${calon.kategori} untuk ${calon.lokasi} pada '
      '${formatTanggal(calon.tanggal)}. Periksa daftar sebelum mengirim lagi.',
    );
  }
}
