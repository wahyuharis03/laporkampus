import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Keadaan kosong yang dipakai ulang di beberapa halaman.
///
/// Wireframe Minggu 4 mewajibkan minimal satu keadaan kosong terlihat:
/// pengguna baru belum punya data, jadi halaman harus menjelaskan
/// dan mengarahkan, bukan menampilkan area kosong tanpa keterangan.
class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.pesan,
    this.petunjuk,
  });

  final IconData ikon;
  final String pesan;
  final String? petunjuk;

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
          ],
        ),
      ),
    );
  }
}
