import '../data/data_laporan.dart';

/// Aturan bisnis LaporKampus, terpisah dari lapisan data.
///
/// Sebelumnya isi berkas ini menumpang di `layanan/layanan_data.dart`,
/// bercampur dengan `abstract class` kontrak. Akibatnya lapisan domain tidak
/// bisa dibaca sebagai aturan tersendiri: orang yang membuka berkas kontrak
/// menemukan fungsi pemeriksaan di antara deklarasi method.
///
/// Pemisahan ini juga yang membuat aturan bisa diuji tanpa Firestore —
/// `test/widget_test.dart` memanggil fungsinya langsung, dan
/// `LayananFirestore` maupun `LayananMemori` memakai fungsi yang sama
/// (materi Minggu 11 slide 9: aturan ditulis sekali, dipakai dua tempat).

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

/// Menolak perubahan laporan milik akun lain, atau yang statusnya sudah final.
///
/// Materi Minggu 11 slide 9: aturan yang sama ditulis di kode (agar pesan
/// galat jelas) dan di Security Rules (agar data aman).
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
