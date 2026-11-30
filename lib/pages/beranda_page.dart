import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../layanan/auth_layanan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';
import '../widgets/foto_kampus.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/label_status.dart';
import 'detail_laporan_page.dart';
import 'form_laporan_page.dart';

/// Halaman Beranda (H2 pada sitemap Minggu 3).
///
/// Sejak Minggu 10 halaman ini tidak lagi menyimpan daftar sendiri. Ia
/// membaca stream Firestore, sehingga setiap perubahan dokumen langsung
/// terlihat tanpa memuat ulang halaman (materi Minggu 10 slide 17).
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.uid});

  final String uid;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  Stream<List<Laporan>>? _stream;
  Stream<String?>? _nama;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;

    // Stream dibuat sekali, bukan di dalam build. Kalau dibuat di build,
    // setiap kali halaman digambar ulang langganan Firestore ikut dibuat
    // ulang dan daftar berkedip.
    final LayananData layanan = LingkupData.of(context).layanan;
    _stream = layanan.streamLaporanSaya(widget.uid);
    _nama = layanan.streamNamaPengguna(widget.uid);
  }

  void _muatUlang() {
    final LayananData layanan = LingkupData.of(context).layanan;
    setState(() {
      _stream = layanan.streamLaporanSaya(widget.uid);
    });
  }

  Future<void> _bukaFormLaporan() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (BuildContext context) {
        return FormLaporanPage(uid: widget.uid);
      }),
    );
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

  @override
  Widget build(BuildContext context) {
    final bool adaRail = MediaQuery.sizeOf(context).width >= 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        titleSpacing: tepiJudul(context, 980, adaRail: adaRail),
        actions: <Widget>[
          // Keluar memicu authStateChanges(), lalu CekStatusLogin
          // mengembalikan pengguna ke halaman masuk.
          //
          // Di layar lebar tombol ini tidak ditampilkan karena sudah ada
          // tombol Keluar di dasar sidebar. Dua tombol dengan fungsi sama
          // pada satu layar hanya membuat bingung.
          if (!adaRail)
            IconButton(
              tooltip: 'Keluar',
              icon: const Icon(Icons.logout, size: 20),
              onPressed: () => AuthLayanan.keluar(),
            ),
          const Padding(
            padding: EdgeInsets.only(right: 20),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: maroon,
              child: Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Laporan>>(
        stream: _stream,
        builder: (
          BuildContext context,
          AsyncSnapshot<List<Laporan>> snapshot,
        ) {
          final List<Laporan> data = snapshot.data ?? const <Laporan>[];
          final List<Laporan> terbaru = data.take(3).toList(growable: false);
          final bool memuat =
              snapshot.connectionState == ConnectionState.waiting;
          final Object? galat = snapshot.error;

          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      StreamBuilder<String?>(
                        stream: _nama,
                        builder: (
                          BuildContext context,
                          AsyncSnapshot<String?> nama,
                        ) {
                          return _Sapuan(
                            nama: nama.data,
                            onBuatLaporan: _bukaFormLaporan,
                          );
                        },
                      ),
                      const SizedBox(height: jarakBesar),
                      if (galat != null)
                        _KotakGalat(
                          pesan: pesanDariGalat(galat),
                          onCobaLagi: _muatUlang,
                        )
                      else ...<Widget>[
                        _BarisRingkasan(data: data),
                        const SizedBox(height: jarakBesar),
                        Row(
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                'Laporan Terbaru',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: teksUtama,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            if (terbaru.isNotEmpty)
                              Text(
                                '${terbaru.length} terakhir',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: teksSekunder,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: jarakSedang),
                        if (memuat)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: jarakBesar,
                            ),
                            child: Center(
                              child: CircularProgressIndicator(color: maroon),
                            ),
                          )
                        else if (terbaru.isEmpty)
                          const SizedBox(
                            height: 240,
                            child: KeadaanKosong(
                              ikon: Icons.inbox_outlined,
                              pesan: 'Belum ada laporan',
                              petunjuk: 'Tekan tombol Buat Laporan untuk '
                                  'mengirim laporan pertama Anda.',
                            ),
                          )
                        else
                          for (final Laporan laporan in terbaru)
                            ...<Widget>[
                              _KartuLaporan(
                                laporan: laporan,
                                onTap: () => _bukaDetail(laporan),
                              ),
                              const SizedBox(height: 10),
                            ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Empat kartu ringkasan. Di layar sempit disusun dua per baris supaya
/// angkanya tetap terbaca, bukan diperkecil sampai tidak terbaca.
class _BarisRingkasan extends StatelessWidget {
  const _BarisRingkasan({required this.data});

  final List<Laporan> data;

  @override
  Widget build(BuildContext context) {
    final List<Widget> kartu = <Widget>[
      _KartuRingkasan(
        label: 'Total',
        nilai: hitungLaporan(data),
        warna: teksUtama,
        ikon: Icons.inventory_2_outlined,
      ),
      _KartuRingkasan(
        label: 'Menunggu',
        nilai: hitungLaporan(data, status: statusMenunggu),
        warna: warnaMenunggu,
        ikon: Icons.schedule_outlined,
      ),
      _KartuRingkasan(
        label: 'Diproses',
        nilai: hitungLaporan(data, status: statusDiproses),
        warna: maroon,
        ikon: Icons.autorenew_outlined,
      ),
      _KartuRingkasan(
        label: 'Selesai',
        nilai: hitungLaporan(data, status: statusSelesai),
        warna: warnaBerhasil,
        ikon: Icons.check_circle_outline,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints batas) {
        if (batas.maxWidth >= 700) {
          return Row(
            children: <Widget>[
              for (int i = 0; i < kartu.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: kartu[i]),
              ],
            ],
          );
        }

        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: kartu[0]),
                const SizedBox(width: 10),
                Expanded(child: kartu[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: kartu[2]),
                const SizedBox(width: 10),
                Expanded(child: kartu[3]),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({
    required this.label,
    required this.nilai,
    required this.warna,
    required this.ikon,
  });

  final String label;
  final int nilai;
  final Color warna;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusKartu),
        border: Border.all(color: garisNetral),
        boxShadow: bayanganLembut,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(ikon, size: 19, color: warna),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$nilai',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: warna,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: teksSekunder,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakGalat extends StatelessWidget {
  const _KotakGalat({required this.pesan, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(jarakSedang),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusKartu),
        border: Border.all(color: warnaGalat.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.cloud_off_outlined, color: warnaGalat, size: 20),
              SizedBox(width: jarakKecil),
              Expanded(
                child: Text(
                  'Gagal memuat laporan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: teksUtama,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: jarakKecil),
          Text(
            pesan,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: teksSekunder,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onCobaLagi,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

/// Kepala halaman: sapaan, kalimat ajakan, dan tombol utama.
class _Sapuan extends StatelessWidget {
  const _Sapuan({required this.nama, required this.onBuatLaporan});

  final String? nama;
  final VoidCallback onBuatLaporan;

  @override
  Widget build(BuildContext context) {
    final String sapaan = (nama == null || nama!.isEmpty)
        ? 'Selamat Datang!'
        : 'Halo, $nama';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints batas) {
        final double lebar = batas.maxWidth;

        // Di bawah 820 px foto tidak muat tanpa menabrak teks, jadi kepala
        // halaman dibiarkan sebagai gradien bersih.
        final bool adaFoto = lebar >= 820;
        final double lebarFoto = adaFoto ? lebar * 0.38 : 0;
        final double lebarTeks = adaFoto
            ? (lebar - lebarFoto - 72).clamp(240.0, 520.0)
            : 520.0;

        return Container(
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            gradient: gradienMaroon,
            borderRadius: BorderRadius.circular(20),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: maroon.withValues(alpha: 0.22),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: <Widget>[
              if (adaFoto)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: lebarFoto,
                  child: ShaderMask(
                    // Tepi kiri foto dilebur ke maroon, sehingga tidak ada
                    // garis potong yang terlihat seperti gambar ditempel.
                    shaderCallback: (Rect area) {
                      return const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: <Color>[
                          Color(0x00000000),
                          Color(0x8C000000),
                          Color(0xE6000000),
                          Color(0xFF000000),
                        ],
                        stops: <double>[0, 0.34, 0.72, 1],
                      ).createShader(area);
                    },
                    blendMode: BlendMode.dstIn,
                    child: const FotoKampus(alignment: Alignment.center),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 26, 26, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Text(
                        sapaan,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ada fasilitas yang perlu diperbaiki?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: lebarTeks),
                      child: Text(
                        'Laporkan kendala fasilitas kampus agar tim Sarpras '
                        'dapat segera menanganinya.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13.5,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: onBuatLaporan,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: maroon,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(radiusIsian),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text('Buat Laporan'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KartuLaporan extends StatelessWidget {
  const _KartuLaporan({required this.laporan, required this.onTap});

  final Laporan laporan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusKartu),
        border: Border.all(color: garisNetral),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radiusKartu),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: maroon.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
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
                      Text(
                        laporan.lokasi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: teksUtama,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${laporan.kategori} • ${formatTanggal(laporan.tanggal)}',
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
                const SizedBox(width: 10),
                LabelStatus(status: laporan.status),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: teksSekunder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
