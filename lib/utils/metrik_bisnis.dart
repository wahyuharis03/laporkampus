/// Metrik bisnis untuk dashboard pengelola.
///
/// Seluruh isi berkas ini murni: masukannya list, keluarannya angka. Tidak
/// ada widget, tidak ada Firestore, tidak ada state. Pola ini diambil dari
/// materi Minggu 15 slide 9 — metrik dihitung di berkas utilitas supaya
/// cepat, konsisten di semua layar, dan bisa di-unit-test tanpa membangun
/// antarmuka.
///
/// Kalau perhitungan ini ditulis langsung di dalam widget, setiap layar
/// yang membutuhkannya akan menghitung ulang dengan cara yang sedikit
/// berbeda, dan tidak ada satu pun yang bisa diuji tanpa membuka aplikasi.
library;

import '../data/data_laporan.dart';

/// Satu baris utilisasi: berapa laporan pada satu lokasi.
class UtilisasiRuang {
  const UtilisasiRuang({required this.nama, required this.jumlah});

  final String nama;
  final int jumlah;
}

/// Hasil perhitungan metrik. Semua angka sudah siap tampil.
class MetrikBisnis {
  const MetrikBisnis({
    required this.totalPengajuan,
    required this.menunggu,
    required this.diproses,
    required this.selesai,
    required this.ditolak,
    required this.tingkatPersetujuan,
    required this.unitTerlayani,
    required this.utilisasiPerRuang,
    required this.ruangTersedia,
    required this.ruangPerbaikan,
  });

  /// Jumlah seluruh laporan, apa pun statusnya.
  final int totalPengajuan;

  /// Laporan yang belum diputuskan — panjang antrean pengelola.
  final int menunggu;

  final int diproses;
  final int selesai;
  final int ditolak;

  /// Persentase 0–100, satu angka di belakang koma.
  ///
  /// Penyebutnya hanya laporan yang **sudah** diputuskan. Menghitung
  /// laporan yang masih menunggu sebagai "tidak disetujui" akan membuat
  /// angka ini turun setiap kali ada laporan baru masuk, padahal belum ada
  /// keputusan apa pun — angka yang bergerak karena sebab yang salah
  /// membuat pengelola mengira kinerjanya memburuk.
  final double tingkatPersetujuan;

  /// Jumlah unit yang laporannya sudah disetujui (Diproses atau Selesai).
  final int unitTerlayani;

  /// Lokasi dengan laporan terbanyak, urut menurun.
  final List<UtilisasiRuang> utilisasiPerRuang;

  final int ruangTersedia;
  final int ruangPerbaikan;

  /// Benar bila belum ada laporan yang diputuskan sama sekali.
  ///
  /// Layar perlu membedakannya dari "tingkat persetujuan 0%", karena
  /// keduanya sama-sama menghasilkan angka nol.
  bool get belumAdaKeputusan => diproses + selesai + ditolak == 0;
}

/// Menghitung seluruh metrik dari daftar laporan dan daftar ruang.
///
/// Urutan [utilisasiPerRuang] dibuat pasti: jumlah terbanyak lebih dulu,
/// lalu nama A–Z bila jumlahnya sama. Tanpa pemecah seri, dua lokasi dengan
/// jumlah sama bisa bertukar posisi antar-pemanggilan dan membuat test
/// gagal secara acak.
MetrikBisnis hitungMetrikBisnis({
  required List<Laporan> laporan,
  required List<Ruang> ruang,
}) {
  int menunggu = 0;
  int diproses = 0;
  int selesai = 0;
  int ditolak = 0;
  int unitTerlayani = 0;
  final Map<String, int> perLokasi = <String, int>{};

  for (final Laporan l in laporan) {
    switch (l.status) {
      case statusMenunggu:
        menunggu++;
      case statusDiproses:
        diproses++;
        unitTerlayani += l.jumlahUnit;
      case statusSelesai:
        selesai++;
        unitTerlayani += l.jumlahUnit;
      case statusDitolak:
        ditolak++;
      default:
        // Status tak dikenal (mis. salah ketik di Console) dihitung sebagai
        // menunggu: laporan itu tetap butuh keputusan, dan menyembunyikannya
        // dari antrean lebih berbahaya daripada salah menampilkannya.
        menunggu++;
    }

    final String nama = l.lokasi.trim();
    if (nama.isNotEmpty) {
      perLokasi[nama] = (perLokasi[nama] ?? 0) + 1;
    }
  }

  final List<UtilisasiRuang> utilisasi = perLokasi.entries
      .map((MapEntry<String, int> e) =>
          UtilisasiRuang(nama: e.key, jumlah: e.value))
      .toList()
    ..sort((UtilisasiRuang a, UtilisasiRuang b) {
      final int beda = b.jumlah.compareTo(a.jumlah);
      return beda != 0 ? beda : a.nama.compareTo(b.nama);
    });

  final int sudahDiputuskan = diproses + selesai + ditolak;
  final double persetujuan = sudahDiputuskan == 0
      ? 0
      : (diproses + selesai) / sudahDiputuskan * 100;

  int tersedia = 0;
  for (final Ruang r in ruang) {
    if (r.tersedia) tersedia++;
  }

  return MetrikBisnis(
    totalPengajuan: laporan.length,
    menunggu: menunggu,
    diproses: diproses,
    selesai: selesai,
    ditolak: ditolak,
    // Dibulatkan di sini, bukan di layar: dua tempat yang membulatkan
    // sendiri-sendiri mudah menghasilkan angka berbeda pada layar berbeda.
    tingkatPersetujuan: double.parse(persetujuan.toStringAsFixed(1)),
    unitTerlayani: unitTerlayani,
    utilisasiPerRuang: utilisasi,
    ruangTersedia: tersedia,
    ruangPerbaikan: ruang.length - tersedia,
  );
}
