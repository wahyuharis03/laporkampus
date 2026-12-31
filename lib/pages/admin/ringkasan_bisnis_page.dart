import 'package:flutter/material.dart';

import '../../data/data_laporan.dart';
import '../../layanan/lingkup_data.dart';
import '../../layanan/pesan_galat.dart';
import '../../theme/app_theme.dart';
import '../../utils/metrik_bisnis.dart';
import '../../widgets/keadaan_kosong.dart';
import 'bilah_admin.dart';

/// Dashboard bisnis pengelola: empat KPI, utilisasi ruang, kesehatan aset.
///
/// Seluruh angka berasal dari [hitungMetrikBisnis] — fungsi murni di
/// `lib/utils/metrik_bisnis.dart`. Halaman ini tidak menghitung apa pun
/// sendiri; ia hanya menampilkan hasil. Dengan begitu angka di layar ini
/// dan angka di laporan tidak mungkin berbeda cara menghitungnya.
///
/// Materi Minggu 15 slide 9: hitung metrik di berkas utilitas supaya cepat,
/// konsisten, dan mudah diuji.
class RingkasanBisnisPage extends StatefulWidget {
  const RingkasanBisnisPage({super.key, required this.uid});

  final String uid;

  @override
  State<RingkasanBisnisPage> createState() => _RingkasanBisnisPageState();
}

class _RingkasanBisnisPageState extends State<RingkasanBisnisPage> {
  static const double _lebarKonten = 1040;

  Stream<List<Laporan>>? _laporan;
  Future<List<Ruang>>? _ruang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_laporan != null) return;
    final layanan = LingkupData.of(context).layanan;
    _laporan = layanan.streamSemuaLaporan();
    _ruang = layanan.ambilRuang();
  }

  /// Membuka ulang kedua sumber data setelah galat.
  ///
  /// Keduanya dimuat ulang bersama, karena gangguan jaringan yang membuat
  /// satu gagal hampir selalu membuat yang lain gagal juga.
  void _cobaLagi() {
    final layanan = LingkupData.of(context).layanan;
    setState(() {
      _laporan = layanan.streamSemuaLaporan();
      _ruang = layanan.ambilRuang();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BilahAdmin(
        judul: 'Ringkasan Bisnis',
        lebarKonten: _lebarKonten,
      ),
      body: StreamBuilder<List<Laporan>>(
        stream: _laporan,
        builder: (BuildContext context, AsyncSnapshot<List<Laporan>> snapL) {
          return FutureBuilder<List<Ruang>>(
            future: _ruang,
            builder: (
              BuildContext context,
              AsyncSnapshot<List<Ruang>> snapR,
            ) {
              final Object? galat = snapL.error ?? snapR.error;
              final bool memuat =
                  (snapL.connectionState == ConnectionState.waiting &&
                      !snapL.hasData) ||
                  (snapR.connectionState == ConnectionState.waiting &&
                      !snapR.hasData);

              if (galat != null) {
                return KeadaanKosong(
                  ikon: Icons.cloud_off_outlined,
                  pesan: 'Gagal memuat data bisnis',
                  petunjuk: pesanDariGalat(galat),
                  labelAksi: 'Coba lagi',
                  onAksi: _cobaLagi,
                );
              }
              if (memuat) {
                return const Center(
                  child: CircularProgressIndicator(color: maroon),
                );
              }

              final MetrikBisnis m = hitungMetrikBisnis(
                laporan: snapL.data ?? const <Laporan>[],
                ruang: snapR.data ?? const <Ruang>[],
              );

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _lebarKonten),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    children: <Widget>[
                      const Text(
                        'Kinerja penanganan laporan fasilitas kampus.',
                        style: TextStyle(fontSize: 13, color: teksSekunder),
                      ),
                      const SizedBox(height: jarakSedang),
                      _BarisKpi(metrik: m),
                      const SizedBox(height: jarakBesar),
                      _PanelUtilisasi(metrik: m),
                      const SizedBox(height: jarakBesar),
                      _PanelAset(metrik: m),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Empat kartu KPI. Disusun dengan [Wrap] supaya turun menjadi dua baris
/// pada layar sempit tanpa perlu ambang lebar sendiri.
///
/// Lebarnya dihitung dari ruang yang tersedia: selama masih muat dua kartu
/// berdampingan, kartu memakai lebar tetap [_lebarKartu]; begitu ruangnya
/// lebih sempit dari itu, kartu mengisi satu baris penuh. Tanpa aturan
/// kedua, pada layar ponsel kartu 244 px hanya mengisi separuh lebar dan
/// menyisakan ruang kosong di kanan yang terbaca seperti tata letak patah.
class _BarisKpi extends StatelessWidget {
  const _BarisKpi({required this.metrik});

  final MetrikBisnis metrik;

  static const double _lebarKartu = 244;
  static const double _jarak = 12;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints batas) {
        final double lebar = batas.maxWidth < _lebarKartu * 2 + _jarak
            ? batas.maxWidth
            : _lebarKartu;
        return Wrap(
          spacing: _jarak,
          runSpacing: _jarak,
          children: <Widget>[
            _KartuKpi(
              lebar: lebar,
              label: 'Total Pengajuan',
              nilai: '${metrik.totalPengajuan}',
              keterangan: 'Seluruh laporan yang pernah masuk',
              ikon: Icons.assignment_outlined,
              warna: maroon,
            ),
            _KartuKpi(
              lebar: lebar,
              label: 'Perlu Keputusan',
              nilai: '${metrik.menunggu}',
              keterangan: 'Menunggu diproses atau ditolak',
              ikon: Icons.pending_actions_outlined,
              warna: warnaMenunggu,
            ),
            _KartuKpi(
              lebar: lebar,
              label: 'Tingkat Persetujuan',
              nilai: metrik.belumAdaKeputusan
                  ? '—'
                  : '${metrik.tingkatPersetujuan}%',
              keterangan: metrik.belumAdaKeputusan
                  ? 'Belum ada laporan yang diputuskan'
                  : 'Dari ${metrik.diproses + metrik.selesai + metrik.ditolak} '
                      'keputusan',
              ikon: Icons.thumb_up_alt_outlined,
              warna: warnaBerhasil,
            ),
            _KartuKpi(
              lebar: lebar,
              label: 'Unit Terlayani',
              nilai: '${metrik.unitTerlayani}',
              keterangan: 'Unit pada laporan yang disetujui',
              ikon: Icons.build_outlined,
              warna: maroonCerah,
            ),
          ],
        );
      },
    );
  }
}

class _KartuKpi extends StatelessWidget {
  const _KartuKpi({
    required this.lebar,
    required this.label,
    required this.nilai,
    required this.keterangan,
    required this.ikon,
    required this.warna,
  });

  final double lebar;
  final String label;
  final String nilai;
  final String keterangan;
  final IconData ikon;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: lebar,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(jarakSedang),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(ikon, size: 18, color: warna),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: teksSekunder,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                nilai,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: warna,
                  letterSpacing: -1,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                keterangan,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: teksSekunder,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Peringkat lokasi dengan laporan terbanyak.
///
/// Batang digambar dengan [FractionallySizedBox], bukan grafik: jumlah
/// lokasi sedikit dan yang dibutuhkan hanya perbandingan panjang. Batangnya
/// diberi teks angka di sebelah kanan, jadi informasi tidak bergantung pada
/// panjang batang saja.
class _PanelUtilisasi extends StatelessWidget {
  const _PanelUtilisasi({required this.metrik});

  final MetrikBisnis metrik;

  @override
  Widget build(BuildContext context) {
    final List<UtilisasiRuang> baris =
        metrik.utilisasiPerRuang.take(5).toList(growable: false);
    final int tertinggi = baris.isEmpty ? 0 : baris.first.jumlah;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(jarakBesar),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Utilisasi per Ruang',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: teksUtama,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Lima lokasi dengan laporan terbanyak.',
              style: TextStyle(fontSize: 12, color: teksSekunder),
            ),
            const SizedBox(height: jarakSedang),
            if (baris.isEmpty)
              const Text(
                'Belum ada laporan yang mencatat lokasi.',
                style: TextStyle(fontSize: 13, color: teksSekunder),
              )
            else
              for (final UtilisasiRuang u in baris) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              u.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: teksUtama,
                              ),
                            ),
                          ),
                          Text(
                            '${u.jumlah} laporan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: teksSekunder,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 8,
                          color: garisNetral,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: tertinggi == 0
                                ? 0
                                : u.jumlah / tertinggi,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(color: maroon),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _PanelAset extends StatelessWidget {
  const _PanelAset({required this.metrik});

  final MetrikBisnis metrik;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(jarakBesar),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Kesehatan Aset',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: teksUtama,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Jumlah ruang yang dapat dipakai dibandingkan yang diperbaiki.',
              style: TextStyle(fontSize: 12, color: teksSekunder),
            ),
            const SizedBox(height: jarakSedang),
            Row(
              children: <Widget>[
                _AngkaAset(
                  label: 'Tersedia',
                  nilai: metrik.ruangTersedia,
                  warna: warnaBerhasil,
                ),
                const SizedBox(width: 28),
                _AngkaAset(
                  label: 'Diperbaiki',
                  nilai: metrik.ruangPerbaikan,
                  warna: warnaMenunggu,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AngkaAset extends StatelessWidget {
  const _AngkaAset({
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final String label;
  final int nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$nilai',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: warna,
            letterSpacing: -0.8,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: teksSekunder),
        ),
      ],
    );
  }
}
