import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../theme/app_theme.dart';

/// Chip status laporan.
///
/// Status tidak pernah disampaikan lewat warna saja; teksnya selalu ikut
/// ditampilkan, sesuai aturan gaya Minggu 4. Titik kecil di depan teks hanya
/// penguat, bukan pengganti: ia tetap terbaca oleh pembaca layar sebagai
/// bagian dari label yang sama.
class LabelStatus extends StatelessWidget {
  const LabelStatus({super.key, required this.status});

  final String status;

  Color get _warna {
    switch (status) {
      case statusSelesai:
        return warnaBerhasil;
      case statusDiproses:
        return maroon;
      case statusDitolak:
        return warnaGalat;
      default:
        return warnaMenunggu;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color warna = _warna;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: warna.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: warna,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
