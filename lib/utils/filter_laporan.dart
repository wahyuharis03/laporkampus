/// Penyaring dan penghitung laporan.
///
/// Fungsi di berkas ini sengaja murni: masukannya list dan kata kunci,
/// keluarannya list baru. Tidak ada yang menyentuh widget, Firestore, atau
/// state. Karena itu aturan pencarian hanya ditulis di satu tempat dan bisa
/// diuji tanpa membangun antarmuka.
///
/// Tempat penyaringan dipilih di Dart, bukan sebagai query Firestore,
/// mengikuti materi Minggu 13: daftar laporan milik satu pengguna masih
/// kecil, sehingga satu langganan stream sudah cukup. Memindahkannya ke
/// query akan menambah biaya baca dan menuntut composite index setiap kali
/// filter berubah.
library;

import '../data/data_laporan.dart';

/// Status yang berarti "jangan saring status".
const String semuaStatus = 'Semua';

/// Kunci pada [hitungStatus] untuk jumlah seluruh laporan.
const String kunciTotal = 'total';

/// Merapikan kata kunci: buang spasi di tepi dan samakan huruf jadi kecil.
///
/// Dipisah supaya bilah cari dan chip status memakai aturan yang sama
/// persis. Tanpa ini, "  Gedung  " dan "gedung" akan memberi hasil berbeda.
String rapikanKataKunci(String kataKunci) => kataKunci.trim().toLowerCase();

/// Benar bila pengguna sedang memakai pencarian atau filter status.
///
/// Dipakai untuk membedakan dua sebab daftar kosong: memang belum ada data,
/// atau ada data tetapi tidak lolos saringan.
bool filterAktif({String kataKunci = '', String status = semuaStatus}) {
  return rapikanKataKunci(kataKunci).isNotEmpty || status != semuaStatus;
}

/// Menyaring laporan berdasarkan kata kunci dan status.
///
/// Kata kunci dicocokkan ke lokasi, kategori, deskripsi, dan tanggal. Tanggal
/// dicocokkan dalam dua bentuk: "30 Nov 2026" seperti yang tampil di kartu,
/// dan "2026-11-30" seperti yang tersimpan, supaya pengguna bisa mengetik
/// keduanya.
///
/// Kata kunci kosong berarti semua laporan dikembalikan. Status [semuaStatus]
/// berarti status tidak ikut menyaring.
List<Laporan> saringLaporan(
  List<Laporan> daftar, {
  String kataKunci = '',
  String status = semuaStatus,
}) {
  final String kunci = rapikanKataKunci(kataKunci);
  final bool saringStatus = status.isNotEmpty && status != semuaStatus;

  return daftar.where((Laporan laporan) {
    if (saringStatus && laporan.status != status) return false;
    if (kunci.isEmpty) return true;

    return _mengandung(laporan.lokasi, kunci) ||
        _mengandung(laporan.kategori, kunci) ||
        _mengandung(laporan.deskripsi, kunci) ||
        _mengandung(formatTanggal(laporan.tanggal), kunci) ||
        _mengandung(tanggalIso(laporan.tanggal), kunci);
  }).toList(growable: false);
}

bool _mengandung(String nilai, String kunci) {
  return nilai.toLowerCase().contains(kunci);
}

/// Menghitung jumlah laporan per status.
///
/// Wajib dipanggil dengan **daftar lengkap**, bukan hasil saringan. Kalau
/// dihitung dari hasil saringan, angka pada chip ikut berubah setiap kali
/// pengguna memilih filter — dan chip yang angkanya berubah tidak bisa
/// dipakai memutuskan filter mana yang masih ada isinya.
Map<String, int> hitungStatus(List<Laporan> daftar) {
  final Map<String, int> hasil = <String, int>{
    for (final String status in daftarStatus) status: 0,
  };

  for (final Laporan laporan in daftar) {
    // Dokumen lama bisa saja belum punya status. Perlakukan sebagai
    // Menunggu, sama seperti yang dilakukan pembaca dokumen.
    final String kunci = laporan.status.isEmpty ? statusMenunggu : laporan.status;
    hasil[kunci] = (hasil[kunci] ?? 0) + 1;
  }

  hasil[kunciTotal] = daftar.length;
  return hasil;
}
