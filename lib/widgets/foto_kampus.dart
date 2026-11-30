import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Foto gedung kampus sebagai latar dekoratif.
///
/// Dipakai di panel login dan kepala halaman Beranda. Gambarnya selalu
/// ditutup lapisan maroon oleh pemanggil, supaya teks putih di atasnya tetap
/// terbaca — foto ini hiasan, bukan isi.
///
/// Berkasnya ada di `assets/gambar/kampus.jpg` dan didaftarkan pada
/// `pubspec.yaml`. Untuk menggantinya dengan foto kampus sendiri, timpa
/// berkas itu dengan nama yang sama, lalu jalankan ulang aplikasi (hot reload
/// tidak cukup untuk aset baru).
class FotoKampus extends StatelessWidget {
  const FotoKampus({
    super.key,
    this.alignment = Alignment.centerRight,
  });

  /// Bagian foto yang dipertahankan saat ukurannya dipotong.
  final Alignment alignment;

  static const String aset = 'assets/gambar/kampus.jpg';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      aset,
      fit: BoxFit.cover,
      alignment: alignment,
      // Bila berkas hilang atau gagal dibaca, halaman tetap tampil dengan
      // latar maroon polos, bukan kotak galat abu-abu.
      errorBuilder: (
        BuildContext context,
        Object error,
        StackTrace? stackTrace,
      ) {
        return const ColoredBox(color: maroon);
      },
    );
  }
}
