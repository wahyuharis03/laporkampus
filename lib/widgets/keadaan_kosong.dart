import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Keadaan kosong yang dipakai ulang di beberapa halaman.
///
/// Wireframe Minggu 4 mewajibkan minimal satu keadaan kosong terlihat:
/// pengguna baru belum punya data, jadi halaman harus menjelaskan
/// dan mengarahkan, bukan menampilkan area kosong tanpa keterangan.
///
/// Sejak Minggu 14 widget ini juga dipakai untuk keadaan **galat**. Dulu
/// keadaan galat hanya berisi kalimat, sehingga pengguna yang kehilangan
/// sinyal terkurung di layar tanpa jalan keluar: satu-satunya cara pulih
/// adalah menutup aplikasi. [labelAksi] dan [onAksi] memberi jalan keluar
/// itu (materi Minggu 14, BUG-03). Keduanya opsional supaya keadaan
/// "belum ada data" dan "tidak cocok" — yang tidak butuh pemulihan —
/// tetap memakai widget ini tanpa tombol.
class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.pesan,
    this.petunjuk,
    this.labelAksi,
    this.onAksi,
  });

  final IconData ikon;
  final String pesan;
  final String? petunjuk;

  /// Teks tombol pemulihan, misalnya "Coba lagi".
  ///
  /// Tombol hanya digambar bila [labelAksi] **dan** [onAksi] sama-sama
  /// terisi. Memeriksa keduanya, bukan salah satu, supaya tombol tidak
  /// pernah muncul tanpa aksi — tombol mati lebih membingungkan daripada
  /// tidak ada tombol sama sekali.
  final String? labelAksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(jarakBesar),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    maroon.withValues(alpha: 0.12),
                    maroon.withValues(alpha: 0.04),
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: maroon.withValues(alpha: 0.12)),
              ),
              child: Icon(ikon, size: 32, color: maroon),
            ),
            const SizedBox(height: jarakSedang),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: teksUtama,
              ),
            ),
            if (petunjuk != null) ...<Widget>[
              const SizedBox(height: jarakKecil),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(
                  petunjuk!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: teksSekunder,
                  ),
                ),
              ),
            ],
            if (labelAksi != null && onAksi != null) ...<Widget>[
              const SizedBox(height: jarakSedang),
              OutlinedButton.icon(
                onPressed: onAksi,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(labelAksi!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
