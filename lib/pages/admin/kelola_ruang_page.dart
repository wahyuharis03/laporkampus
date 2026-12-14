import 'package:flutter/material.dart';

import '../../data/data_laporan.dart';
import '../../layanan/lingkup_data.dart';
import '../../layanan/pesan_galat.dart';
import '../../theme/app_theme.dart';
import '../../widgets/keadaan_kosong.dart';
import 'bilah_admin.dart';

/// Kelola master ruang: menandai ruang yang sedang diperbaiki.
///
/// Yang bisa diubah hanya sakelar ketersediaan. Nama dan lokasi ruang
/// sengaja tidak dapat disunting dari sini: data master diubah lewat
/// Firebase Console, dan `firestore.rules` memang hanya mengizinkan
/// perubahan field `tersedia` oleh pengelola. Membiarkan layar ini
/// menawarkan suntingan yang pasti ditolak server hanya akan menimbulkan
/// pesan galat yang membingungkan.
class KelolaRuangPage extends StatefulWidget {
  const KelolaRuangPage({super.key, required this.uid});

  final String uid;

  @override
  State<KelolaRuangPage> createState() => _KelolaRuangPageState();
}

class _KelolaRuangPageState extends State<KelolaRuangPage> {
  static const double _lebarKonten = 1040;

  Future<List<Ruang>>? _ruang;
  String? _idSedangSimpan;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ruang ??= LingkupData.of(context).layanan.ambilRuang();
  }

  void _muatUlang() {
    setState(() {
      _ruang = LingkupData.of(context).layanan.ambilRuang();
    });
  }

  Future<void> _ubah(Ruang ruang, bool tersedia) async {
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);
    setState(() => _idSedangSimpan = ruang.idRuang);
    try {
      await LingkupData.of(context)
          .layanan
          .simpanKetersediaanRuang(idRuang: ruang.idRuang, tersedia: tersedia);
      pesan.showSnackBar(
        SnackBar(
          content: Text(
            tersedia
                ? '${ruang.namaRuang} ditandai tersedia.'
                : '${ruang.namaRuang} ditandai sedang diperbaiki.',
          ),
          backgroundColor: tersedia ? warnaBerhasil : warnaMenunggu,
        ),
      );
      if (mounted) _muatUlang();
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
        ),
      );
    } finally {
      if (mounted) setState(() => _idSedangSimpan = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BilahAdmin(
        judul: 'Kelola Ruang',
        lebarKonten: _lebarKonten,
      ),
      body: FutureBuilder<List<Ruang>>(
        future: _ruang,
        builder: (
          BuildContext context,
          AsyncSnapshot<List<Ruang>> snapshot,
        ) {
          if (snapshot.hasError) {
            return KeadaanKosong(
              ikon: Icons.cloud_off_outlined,
              pesan: 'Gagal memuat daftar ruang',
              petunjuk: pesanDariGalat(snapshot.error!),
              labelAksi: 'Coba lagi',
              onAksi: _muatUlang,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: maroon),
            );
          }

          final List<Ruang> daftar = snapshot.data ?? const <Ruang>[];
          final int tersedia = daftar.where((Ruang r) => r.tersedia).length;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _lebarKonten),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: <Widget>[
                  Text(
                    '$tersedia dari ${daftar.length} ruang dapat dipakai. '
                    'Ruang yang ditandai diperbaiki tetap muncul di form '
                    'laporan, tetapi tercatat sebagai aset tidak sehat.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: teksSekunder,
                    ),
                  ),
                  const SizedBox(height: jarakSedang),
                  for (final Ruang ruang in daftar) ...<Widget>[
                    _BarisRuang(
                      ruang: ruang,
                      sibuk: _idSedangSimpan == ruang.idRuang,
                      onUbah: (bool nilai) => _ubah(ruang, nilai),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarisRuang extends StatelessWidget {
  const _BarisRuang({
    required this.ruang,
    required this.sibuk,
    required this.onUbah,
  });

  final Ruang ruang;
  final bool sibuk;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: (ruang.tersedia ? warnaBerhasil : warnaMenunggu)
                    .withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                ruang.tersedia
                    ? Icons.meeting_room_outlined
                    : Icons.construction_outlined,
                size: 19,
                color: ruang.tersedia ? warnaBerhasil : warnaMenunggu,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ruang.namaRuang,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: teksUtama,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ruang.tersedia ? 'Tersedia' : 'Sedang diperbaiki',
                    style: TextStyle(
                      fontSize: 12,
                      color: ruang.tersedia ? warnaBerhasil : warnaMenunggu,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: ruang.tersedia,
              onChanged: sibuk ? null : onUbah,
            ),
          ],
        ),
      ),
    );
  }
}
