import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';
import '../widgets/gerak.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/label_status.dart';
import 'detail_laporan_page.dart';
import 'form_laporan_page.dart';

/// Halaman Laporan Saya (H4 pada sitemap Minggu 3).
///
/// Sejak Minggu 10 daftar ini berasal dari Firestore dan hanya memuat
/// dokumen milik pengguna yang sedang masuk. Filter status dipakai untuk
/// memperlihatkan keadaan kosong: filter yang tidak punya data akan
/// menampilkan pesan penjelasan, bukan area kosong tanpa keterangan.
///
/// Sejak Minggu 11 setiap kartu punya menu Ubah dan Hapus, aktif hanya
/// selama status laporan masih Menunggu.
class LaporanSayaPage extends StatefulWidget {
  const LaporanSayaPage({super.key, required this.uid});

  final String uid;

  @override
  State<LaporanSayaPage> createState() => _LaporanSayaPageState();
}

class _LaporanSayaPageState extends State<LaporanSayaPage> {
  String? _filter;
  Stream<List<Laporan>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LingkupData.of(context).layanan.streamLaporanSaya(widget.uid);
  }

  void _bukaDetail(Laporan laporan) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            DetailLaporanPage(laporan: laporan, uid: widget.uid),
      ),
    );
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
    // Diambil sebelum await: setelah dialog ditutup, context bisa saja
    // sudah tidak terpasang lagi.
    final LayananData layanan = LingkupData.of(context).layanan;
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);

    // Dialog menyebut data yang akan hilang, bukan sekadar "hapus?".
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus laporan?'),
          content: Text(
            '${laporan.lokasi} — ${laporan.kategori} pada '
            '${formatTanggal(laporan.tanggal)} akan dihapus permanen. '
            'Tindakan ini tidak dapat dibatalkan.',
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

    // Batal, atau dialog ditutup dengan Esc/klik luar: showDialog
    // mengembalikan null, dan tidak ada permintaan yang dikirim ke server.
    if (yakin != true) return;

    try {
      await layanan.hapusLaporan(laporan.id);
      pesan.showSnackBar(
        SnackBar(
          content: Text('Laporan ${laporan.lokasi} dihapus.'),
          backgroundColor: warnaBerhasil,
        ),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Halaman ini hidup di dalam kerangka ber-sidebar, jadi lebar sidebar
    // ikut diperhitungkan. Tanpa itu judul AppBar bergeser ke kanan
    // sekitar 120 px dari kolom isinya pada layar lebar.
    final bool adaRail = MediaQuery.sizeOf(context).width >= 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Saya'),
        titleSpacing: tepiJudul(context, 760, adaRail: adaRail),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Kelola semua laporan yang pernah Anda buat.',
                      style: TextStyle(
                        fontSize: 13,
                        color: teksSekunder,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: <Widget>[
                          _ChipFilter(
                            label: 'Semua',
                            aktif: _filter == null,
                            onTap: () => setState(() => _filter = null),
                          ),
                          for (final String status in daftarStatus)
                            _ChipFilter(
                              label: status,
                              aktif: _filter == status,
                              onTap: () => setState(() => _filter = status),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Laporan>>(
                  stream: _stream,
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<List<Laporan>> snapshot,
                  ) {
                    if (snapshot.hasError) {
                      return KeadaanKosong(
                        ikon: Icons.cloud_off_outlined,
                        pesan: 'Gagal memuat laporan',
                        petunjuk: pesanDariGalat(snapshot.error!),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: maroon),
                      );
                    }

                    final List<Laporan> semua =
                        snapshot.data ?? const <Laporan>[];
                    final List<Laporan> data = _filter == null
                        ? semua
                        : semua
                            .where((Laporan l) => l.status == _filter)
                            .toList();

                    if (data.isEmpty) {
                      return KeadaanKosong(
                        ikon: Icons.inbox_outlined,
                        pesan: _filter == null
                            ? 'Belum ada laporan'
                            : 'Tidak ada laporan berstatus $_filter',
                        petunjuk: _filter == null
                            ? 'Laporan yang Anda kirim akan muncul di sini.'
                            : 'Coba pilih filter lain atau kirim laporan baru '
                                'dari halaman Beranda.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: data.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final Laporan laporan = data[index];
                        return _KartuLaporanSaya(
                          laporan: laporan,
                          onTap: () => _bukaDetail(laporan),
                          onUbah: () => _bukaUbah(laporan),
                          onHapus: () => _konfirmasiHapus(laporan),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu laporan dengan menu aksi.
///
/// Menu dinonaktifkan bila status bukan Menunggu. Ini lapisan pertama dari
/// tiga lapis pengaman (materi Minggu 11 slide 11) — lapisan yang boleh
/// dilewati siapa pun, karena itu lapisan layanan dan Rules tetap memeriksa
/// hal yang sama.
class _KartuLaporanSaya extends StatelessWidget {
  const _KartuLaporanSaya({
    required this.laporan,
    required this.onTap,
    required this.onUbah,
    required this.onHapus,
  });

  final Laporan laporan;
  final VoidCallback onTap;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    // Bayangan digambar oleh KartuAngkat, bukan oleh Card. Dengan begitu
    // kartu bisa terangkat saat disorot kursor tanpa kehilangan jenis
    // widget Card yang dipakai widget test untuk menemukan kartu ini.
    return KartuAngkat(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: maroon.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.report_outlined,
                        color: maroon,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 1),
                          Text(
                            laporan.lokasi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: teksUtama,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${laporan.kategori} • '
                            '${formatTanggal(laporan.tanggal)} • '
                            '${laporan.jumlahUnit} unit',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: teksSekunder,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: laporan.bisaDiubah
                          ? 'Ubah atau hapus'
                          : 'Hanya laporan berstatus Menunggu yang dapat diubah',
                      enabled: laporan.bisaDiubah,
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      icon: Icon(
                        Icons.more_vert,
                        color: laporan.bisaDiubah ? teksSekunder : garisNetral,
                      ),
                      onSelected: (String nilai) {
                        if (nilai == 'ubah') onUbah();
                        if (nilai == 'hapus') onHapus();
                      },
                      itemBuilder: (BuildContext context) {
                        return const <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'ubah',
                            child: Text('Ubah'),
                          ),
                          PopupMenuItem<String>(
                            value: 'hapus',
                            child: Text('Hapus'),
                          ),
                        ];
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    laporan.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: teksSekunder,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    children: <Widget>[
                      LabelStatus(status: laporan.status),
                      const Spacer(),
                      const Text(
                        'Lihat detail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: maroon,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: maroon,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipFilter extends StatelessWidget {
  const _ChipFilter({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: jarakKecil),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
          color: aktif ? Colors.white : teksSekunder,
        ),
        selectedColor: maroon,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: aktif ? maroon : garisNetral,
        ),
      ),
    );
  }
}
