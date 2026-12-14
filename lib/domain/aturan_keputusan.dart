/// Aturan keputusan pengelola atas sebuah laporan.
///
/// Dipisahkan dari `aturan_laporan.dart` karena menjawab pertanyaan yang
/// berbeda: berkas itu mengatur apa yang boleh dilakukan **pemohon**,
/// berkas ini mengatur apa yang boleh dilakukan **admin**.
///
/// Sama seperti aturan pemohon, fungsi di sini dipakai bersama oleh
/// `LayananFirestore` dan `LayananMemori`, sehingga pesan galat yang muncul
/// di aplikasi dan di test berasal dari satu sumber (materi Minggu 15).
library;

import '../data/data_laporan.dart';
import 'aturan_laporan.dart';

/// Panjang minimal alasan penolakan.
///
/// Lima karakter cukup untuk membedakan alasan sungguhan dari satu huruf
/// asal tekan, tetapi tidak memaksa pengelola menulis paragraf. Angka ini
/// juga dipakai di `firestore.rules`; kalau salah satunya diubah, keduanya
/// harus diubah bersama.
const int panjangAlasanMinimal = 5;

/// Status yang boleh dipilih pengelola, berurutan sesuai alur kerja.
const List<String> statusKeputusan = <String>[
  statusDiproses,
  statusSelesai,
  statusDitolak,
];

/// Benar bila [status] termasuk keputusan pengelola.
bool statusBolehDiputuskan(String status) => statusKeputusan.contains(status);

/// Menolak keputusan yang tidak sah.
///
/// Tiga hal yang diperiksa, semuanya alasan yang benar-benar bisa terjadi:
///
/// 1. **Status tujuan dikenal.** Salah ketik di sisi pemanggil tidak boleh
///    menghasilkan dokumen berstatus asing yang tidak bisa disaring siapa pun.
/// 2. **Belum final.** Laporan Selesai atau Ditolak sudah selesai urusannya.
///    Mengubahnya lagi akan menghapus jejak keputusan pertama, dan pemohon
///    yang sudah menerima kabar tidak akan tahu ada perubahan.
/// 3. **Alasan penolakan cukup panjang.** Penolakan tanpa alasan membuat
///    pemohon mengirim ulang laporan yang sama, sehingga pekerjaan
///    pengelola bertambah — persis anti-pola pada materi Minggu 15 slide 14.
void pastikanKeputusanSah({
  required Laporan laporan,
  required String statusBaru,
  required String catatan,
}) {
  if (!statusBolehDiputuskan(statusBaru)) {
    throw OperasiDitolakException(
      'Status "$statusBaru" bukan keputusan pengelola yang dikenal.',
    );
  }

  if (laporan.status == statusSelesai || laporan.status == statusDitolak) {
    throw OperasiDitolakException(
      'Laporan sudah ${laporan.status} dan tidak dapat diputuskan lagi.',
    );
  }

  if (statusBaru == laporan.status) {
    throw OperasiDitolakException(
      'Laporan sudah berstatus ${laporan.status}.',
    );
  }

  if (statusBaru == statusDitolak &&
      catatan.trim().length < panjangAlasanMinimal) {
    throw const OperasiDitolakException(
      'Alasan penolakan wajib diisi minimal $panjangAlasanMinimal karakter '
      'supaya pemohon tahu apa yang harus diperbaiki.',
    );
  }
}
