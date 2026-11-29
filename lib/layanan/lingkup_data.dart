import 'package:flutter/widgets.dart';

import 'layanan_data.dart';

/// Menyediakan [layanan] ke seluruh halaman.
///
/// Ditempatkan DI ATAS MaterialApp, bukan di dalam `home`. Alasannya:
/// halaman hasil `Navigator.push` (Form Laporan, Detail Laporan) adalah
/// rute saudara, bukan keturunan `home`. Kalau lingkup ini diletakkan di
/// dalam `home`, halaman yang didorong tidak akan menemukannya.
///
/// UID tidak disimpan di sini karena baru diketahui setelah login.
/// Halaman yang membutuhkannya menerimanya lewat konstruktor.
class LingkupData extends InheritedWidget {
  const LingkupData({
    super.key,
    required this.layanan,
    required super.child,
  });

  final LayananData layanan;

  static LingkupData of(BuildContext context) {
    final LingkupData? lingkup =
        context.dependOnInheritedWidgetOfExactType<LingkupData>();
    assert(
      lingkup != null,
      'LingkupData tidak ditemukan. Bungkus aplikasi dengan LingkupData '
      'atau pakai LaporKampusApp.',
    );
    return lingkup!;
  }

  @override
  bool updateShouldNotify(LingkupData oldWidget) {
    return oldWidget.layanan != layanan;
  }
}
