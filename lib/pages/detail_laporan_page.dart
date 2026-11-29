import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';
import '../widgets/label_status.dart';
import 'form_laporan_page.dart';

/// Halaman Detail Laporan (H5, prioritas Should).
///
/// Sejak Minggu 11 halaman ini membaca ulang dokumen dari stream, bukan
/// menampilkan salinan yang diterima saat dibuka. Akibatnya: setelah
/// diubah dari form, angka di sini ikut berubah; setelah dihapus, halaman
/// memberi tahu bahwa laporannya sudah tidak ada.
class DetailLaporanPage extends StatefulWidget {
  const DetailLaporanPage({
    super.key,
    required this.laporan,
    required this.uid,
  });

  final Laporan laporan;

  /// UID pemilik laporan. Diteruskan ke form saat pengguna menekan Ubah,
  /// karena halaman hasil Navigator.push tidak mewarisi lingkup di `home`.
  final String uid;

  @override
  State<DetailLaporanPage> createState() => _DetailLaporanPageState();
}

class _DetailLaporanPageState extends State<DetailLaporanPage> {
  Stream<List<Laporan>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LingkupData.of(context)
        .layanan
        .streamLaporanSaya(widget.uid);
  }

  Future<void> _bukaUbah(Laporan laporan) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return FormLaporanPage(laporanAwal: laporan, uid: widget.uid);
        },
      ),
    );
  }

  Future<void> _konfirmasiHapus(Laporan laporan) async {
    final LayananData layanan = LingkupData.of(context).layanan;
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);

    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus laporan?'),
          content: Text(
            '${laporan.lokasi} — ${laporan.kategori} pada '
            '${formatTanggal(laporan.tanggal)} akan dihapus permanen.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (yakin != true) return;

    try {
      await layanan.hapusLaporan(laporan.id);
      navigator.pop();
      pesan.showSnackBar(
        SnackBar(
          content: Text('Laporan ${laporan.lokasi} dihapus.'),
          backgroundColor: warnaBerhasil,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Laporan>>(
      stream: _stream,
      builder: (BuildContext context, AsyncSnapshot<List<Laporan>> snapshot) {
        Laporan? terkini;
        for (final Laporan l in snapshot.data ?? const <Laporan>[]) {
          if (l.id == widget.laporan.id) {
            terkini = l;
            break;
          }
        }

        // Stream sudah mengirim data tetapi dokumennya tidak ada lagi:
        // laporan dihapus dari perangkat lain atau dari halaman ini.
        final bool sudahHilang = snapshot.hasData && terkini == null;
        final Laporan tampil = terkini ?? widget.laporan;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Laporan'),
            actions: <Widget>[
              PopupMenuButton<String>(
                tooltip: tampil.bisaDiubah
                    ? 'Ubah atau hapus'
                    : 'Hanya laporan berstatus Menunggu yang dapat diubah',
                enabled: tampil.bisaDiubah && !sudahHilang,
                icon: Icon(
                  Icons.more_vert,
                  color: tampil.bisaDiubah ? teksSekunder : garisNetral,
                ),
                onSelected: (String nilai) {
                  if (nilai == 'ubah') _bukaUbah(tampil);
                  if (nilai == 'hapus') _konfirmasiHapus(tampil);
                },
                itemBuilder: (BuildContext context) {
                  return const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(value: 'ubah', child: Text('Ubah')),
                    PopupMenuItem<String>(value: 'hapus', child: Text('Hapus')),
                  ];
                },
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: sudahHilang
                  ? _PesanSudahHilang(
                      onKembali: () => Navigator.pop(context),
                    )
                  : _IsiDetail(laporan: tampil),
            ),
          ),
        );
      },
    );
  }
}

class _PesanSudahHilang extends StatelessWidget {
  const _PesanSudahHilang({required this.onKembali});

  final VoidCallback onKembali;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.delete_outline, size: 48, color: teksSekunder),
          const SizedBox(height: jarakSedang),
          const Text(
            'Laporan ini sudah dihapus',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: teksUtama,
            ),
          ),
          const SizedBox(height: jarakKecil),
          const Text(
            'Dokumennya tidak ada lagi di Firestore.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: teksSekunder),
          ),
          const SizedBox(height: jarakBesar),
          OutlinedButton(
            onPressed: onKembali,
            child: const Text('Kembali'),
          ),
        ],
      ),
    );
  }
}

class _IsiDetail extends StatelessWidget {
  const _IsiDetail({required this.laporan});

  final Laporan laporan;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                laporan.lokasi,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: teksUtama,
                ),
              ),
            ),
            const SizedBox(width: jarakKecil),
            LabelStatus(status: laporan.status),
          ],
        ),
        const SizedBox(height: jarakBesar),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(jarakSedang),
            child: Column(
              children: <Widget>[
                _BarisDetail(
                  label: 'Kategori',
                  nilai: laporan.kategori,
                  ikon: Icons.category_outlined,
                ),
                const Divider(height: jarakBesar, color: garisNetral),
                _BarisDetail(
                  label: 'Tingkat urgensi',
                  nilai: laporan.urgensi,
                  ikon: Icons.priority_high_outlined,
                ),
                const Divider(height: jarakBesar, color: garisNetral),
                _BarisDetail(
                  label: 'Tanggal kejadian',
                  nilai: formatTanggal(laporan.tanggal),
                  ikon: Icons.event_outlined,
                ),
                const Divider(height: jarakBesar, color: garisNetral),
                _BarisDetail(
                  label: 'Jumlah unit rusak',
                  nilai: '${laporan.jumlahUnit} unit',
                  ikon: Icons.numbers_outlined,
                ),
                if (laporan.dibuatPada != null) ...<Widget>[
                  const Divider(height: jarakBesar, color: garisNetral),
                  _BarisDetail(
                    label: 'Dibuat pada',
                    nilai: formatTanggal(laporan.dibuatPada!),
                    ikon: Icons.history_outlined,
                  ),
                ],
                if (laporan.diubahPada != null) ...<Widget>[
                  const Divider(height: jarakBesar, color: garisNetral),
                  _BarisDetail(
                    label: 'Terakhir diubah',
                    nilai: formatTanggal(laporan.diubahPada!),
                    ikon: Icons.edit_outlined,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: jarakSedang),
        const Text(
          'Deskripsi',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: teksUtama,
          ),
        ),
        const SizedBox(height: jarakKecil),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(jarakSedang),
            child: Text(
              laporan.deskripsi,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: teksUtama,
              ),
            ),
          ),
        ),
        const SizedBox(height: jarakBesar),
        Container(
          padding: const EdgeInsets.all(jarakSedang),
          decoration: BoxDecoration(
            color: maroon.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.info_outline, size: 18, color: maroon),
              const SizedBox(width: jarakKecil),
              Expanded(
                child: Text(
                  laporan.bisaDiubah
                      ? 'Laporan ini masih berstatus Menunggu, jadi masih '
                          'dapat Anda ubah atau hapus. Setelah tim Sarpras '
                          'memutuskan, datanya terkunci.'
                      : 'Laporan ini sudah diputuskan tim Sarpras, sehingga '
                          'tidak dapat diubah atau dihapus lagi.',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: teksSekunder,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: jarakBesar),
        OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Kembali'),
          style: OutlinedButton.styleFrom(
            foregroundColor: maroon,
            minimumSize: const Size.fromHeight(48),
            side: const BorderSide(color: maroon),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

class _BarisDetail extends StatelessWidget {
  const _BarisDetail({
    required this.label,
    required this.nilai,
    required this.ikon,
  });

  final String label;
  final String nilai;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(ikon, size: 20, color: maroon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: teksSekunder),
          ),
        ),
        Text(
          nilai,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: teksUtama,
          ),
        ),
      ],
    );
  }
}
