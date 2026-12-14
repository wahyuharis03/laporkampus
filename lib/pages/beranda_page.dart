import 'dart:math' as math;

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

/// Halaman Beranda (H2 pada sitemap Minggu 3).
///
/// Sejak Minggu 10 halaman ini tidak lagi menyimpan daftar sendiri. Ia
/// membaca stream Firestore, sehingga setiap perubahan dokumen langsung
/// terlihat tanpa memuat ulang halaman (materi Minggu 10 slide 17).
///
/// Susunan layar lebar sengaja tidak simetris: kolom kiri memuat sapuan
/// dan daftar laporan, kolom kanan memuat ringkasan status yang tingginya
/// tetap. Kolom kanan yang lebih sempit membuat mata langsung menemukan
/// angka, lalu turun ke daftar.
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.uid});

  final String uid;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  Stream<List<Laporan>>? _stream;
  Stream<String?>? _nama;

  /// Berapa kali pengguna menekan "Coba lagi".
  ///
  /// Dipakai sebagai `ValueKey` pada [StreamBuilder] daftar laporan. Kunci
  /// ini bukan syarat mutlak: [_muatUlang] juga membuat objek stream baru,
  /// dan StreamBuilder sudah berlangganan ulang saat objeknya berganti.
  /// Kunci dipasang supaya pemulihan tidak bergantung pada detail itu
  /// (materi Minggu 14 slide 11).
  int _percobaan = 0;

  /// Lebar kolom isi. Dipakai juga oleh AppBar supaya judulnya sejajar.
  static const double _lebarKonten = 1000;

  /// Di bawah lebar ini susunan dua kolom tidak muat, jadi isi ditumpuk.
  static const double _batasBento = 940;

  /// Lebar kolom ringkasan pada susunan dua kolom.
  static const double _lebarSamping = 304;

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
      _percobaan++;
      // Dua langganan dibuat ulang, bukan hanya daftar laporan: gangguan
      // jaringan yang membuat daftar gagal juga membuat sapaan gagal.
      _stream = layanan.streamLaporanSaya(widget.uid);
      _nama = layanan.streamNamaPengguna(widget.uid);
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
        titleSpacing: tepiJudul(context, _lebarKonten, adaRail: adaRail),
        actions: <Widget>[
          // Keluar memicu authStateChanges(), lalu CekStatusLogin
          // mengembalikan pengguna ke halaman masuk.
          //
          // Tombol ini tampil di semua ukuran layar, di kiri logo profil.
          // Sebelumnya di layar lebar ia disembunyikan karena ada tombol
          // Keluar di dasar sidebar; sekarang justru sidebar yang tidak
          // punya tombol itu, jadi AppBar adalah satu-satunya tempatnya.
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, size: 20),
            onPressed: () => LingkupData.of(context).auth.keluar(),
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
        key: ValueKey<int>(_percobaan),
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
                constraints: const BoxConstraints(maxWidth: _lebarKonten),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints batas) {
                      final bool bento = batas.maxWidth >= _batasBento;

                      final Widget sapuan = StreamBuilder<String?>(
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
                      );

                      final Widget daftar = _DaftarLaporan(
                        terbaru: terbaru,
                        memuat: memuat,
                        galat: galat,
                        onCobaLagi: _muatUlang,
                        onBuka: _bukaDetail,
                      );

                      if (bento) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Muncul(child: sapuan),
                                  const SizedBox(height: jarakBesar),
                                  Muncul(indeks: 1, child: daftar),
                                ],
                              ),
                            ),
                            const SizedBox(width: 20),
                            SizedBox(
                              width: _lebarSamping,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  // Panel ringkasan disembunyikan saat galat,
                                  // sama seperti baris ringkasan pada susunan
                                  // bertumpuk. Tanpa ini, donat dan angka nol
                                  // tampil seolah-olah "belum ada laporan",
                                  // padahal datanya gagal dimuat — dua keadaan
                                  // yang sangat berbeda artinya bagi pengguna.
                                  if (galat == null)
                                    Muncul(
                                      indeks: 1,
                                      child: _PanelRingkasan(data: data),
                                    ),
                                  if (galat == null)
                                    const SizedBox(height: jarakSedang),
                                  const Muncul(
                                    indeks: 2,
                                    jarak: 10,
                                    child: _PanelTips(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Muncul(child: sapuan),
                          const SizedBox(height: jarakBesar),
                          if (galat == null) ...<Widget>[
                            Muncul(
                              indeks: 1,
                              child: _BarisRingkasan(data: data),
                            ),
                            const SizedBox(height: jarakBesar),
                          ],
                          Muncul(indeks: 2, child: daftar),
                        ],
                      );
                    },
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

/// Judul bagian "Laporan Terbaru" beserta isinya.
///
/// Dipisah supaya susunan dua kolom dan susunan bertumpuk memakai bagian
/// yang sama, bukan dua salinan kode yang harus dirawat bersamaan.
class _DaftarLaporan extends StatelessWidget {
  const _DaftarLaporan({
    required this.terbaru,
    required this.memuat,
    required this.galat,
    required this.onCobaLagi,
    required this.onBuka,
  });

  final List<Laporan> terbaru;
  final bool memuat;
  final Object? galat;
  final VoidCallback onCobaLagi;
  final ValueChanged<Laporan> onBuka;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Laporan Terbaru',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: teksUtama,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            if (terbaru.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: bayanganKartu,
                ),
                child: Text(
                  '${terbaru.length} terakhir',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: teksSekunder,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: jarakSedang),
        if (galat != null)
          _KotakGalat(pesan: pesanDariGalat(galat!), onCobaLagi: onCobaLagi)
        else if (memuat)
          const KerangkaMuat(banyak: 3)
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
          for (int i = 0; i < terbaru.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Muncul(
              indeks: 2 + i,
              jarak: 10,
              child: _KartuLaporan(
                laporan: terbaru[i],
                onTap: () => onBuka(terbaru[i]),
              ),
            ),
          ],
      ],
    );
  }
}

/// Panel ringkasan pada kolom kanan layar lebar.
///
/// Isinya donat perbandingan status dan tiga baris angka. Donat dipilih
/// daripada grafik batang karena jumlah statusnya hanya tiga: sudut juring
/// lebih cepat dibandingkan daripada tiga batang terpisah.
class _PanelRingkasan extends StatelessWidget {
  const _PanelRingkasan({required this.data});

  final List<Laporan> data;

  @override
  Widget build(BuildContext context) {
    final int menunggu = hitungLaporan(data, status: statusMenunggu);
    final int diproses = hitungLaporan(data, status: statusDiproses);
    final int selesai = hitungLaporan(data, status: statusSelesai);
    final int total = hitungLaporan(data);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusHero),
        boxShadow: bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Ringkasan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: teksUtama,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: maroon.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.donut_small_outlined,
                  size: 16,
                  color: maroon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: _DonatStatus(
              menunggu: menunggu,
              diproses: diproses,
              selesai: selesai,
              total: total,
            ),
          ),
          const SizedBox(height: 20),
          _BarisStatus(
            label: 'Menunggu',
            nilai: menunggu,
            total: total,
            warna: warnaMenunggu,
            ikon: Icons.schedule_outlined,
          ),
          const SizedBox(height: 12),
          _BarisStatus(
            label: 'Diproses',
            nilai: diproses,
            total: total,
            warna: maroon,
            ikon: Icons.autorenew_outlined,
          ),
          const SizedBox(height: 12),
          _BarisStatus(
            label: 'Selesai',
            nilai: selesai,
            total: total,
            warna: warnaBerhasil,
            ikon: Icons.check_circle_outline,
          ),
        ],
      ),
    );
  }
}

/// Donat perbandingan status. Digambar sendiri dengan [CustomPainter]
/// supaya tidak menambah paket grafik hanya untuk satu bentuk.
class _DonatStatus extends StatelessWidget {
  const _DonatStatus({
    required this.menunggu,
    required this.diproses,
    required this.selesai,
    required this.total,
  });

  final int menunggu;
  final int diproses;
  final int selesai;
  final int total;

  static const double _ukuran = 140;
  static const double _tebal = 14;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _ukuran,
      height: _ukuran,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(_ukuran, _ukuran),
            painter: _PelukisDonat(
              bagian: <double>[
                menunggu.toDouble(),
                diproses.toDouble(),
                selesai.toDouble(),
              ],
              warna: const <Color>[warnaMenunggu, maroon, warnaBerhasil],
              total: total,
              tebal: _tebal,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AngkaBerjalan(
                nilai: total,
                gaya: const TextStyle(
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  color: teksUtama,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'laporan',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: teksSekunder,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PelukisDonat extends CustomPainter {
  _PelukisDonat({
    required this.bagian,
    required this.warna,
    required this.total,
    required this.tebal,
  });

  final List<double> bagian;
  final List<Color> warna;
  final int total;
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect kotak = Rect.fromLTWH(
      tebal / 2,
      tebal / 2,
      size.width - tebal,
      size.height - tebal,
    );

    final Paint latar = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..color = const Color(0xFFEFF1F6);
    canvas.drawArc(kotak, 0, math.pi * 2, false, latar);

    if (total <= 0) return;

    // Juring diberi celah kecil supaya batas antarstatus terbaca tanpa
    // perlu garis pemisah.
    //
    // Ujung juring sengaja rata (butt), bukan bulat. Dengan ujung bulat,
    // setengah tebal garis menonjol melewati titik akhir dan celah antar
    // juring ikut tertutup, sehingga sebagian batas status hilang.
    const double celah = 0.055;
    double mulai = -math.pi / 2;

    for (int i = 0; i < bagian.length; i++) {
      if (bagian[i] <= 0) continue;
      final double penuh = math.pi * 2 * (bagian[i] / total);
      final double sapuan = penuh > celah ? penuh - celah : penuh;

      final Paint kuas = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal
        ..strokeCap = StrokeCap.butt
        ..color = warna[i];
      canvas.drawArc(kotak, mulai, sapuan, false, kuas);

      mulai += penuh;
    }
  }

  @override
  bool shouldRepaint(_PelukisDonat lama) {
    return lama.total != total ||
        lama.bagian[0] != bagian[0] ||
        lama.bagian[1] != bagian[1] ||
        lama.bagian[2] != bagian[2];
  }
}

/// Kartu tips singkat pada kolom kanan.
///
/// Bukan hiasan: tiga hal di bawah ini adalah penyebab paling sering sebuah
/// laporan harus ditanyakan ulang ke pelapor. Isinya sengaja tidak
/// menyebut petugas atau tenggat, karena aplikasi ini belum punya peran
/// petugas dan statusnya masih diubah lewat Firebase Console.
class _PanelTips extends StatelessWidget {
  const _PanelTips();

  static const List<String> _tips = <String>[
    'Sebutkan lokasi sampai nama ruang, bukan hanya nama gedung.',
    'Tulis jumlah unit yang rusak supaya petugas bisa menyiapkan alat.',
    'Pantau perubahan status lewat menu Laporan Saya.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusHero),
        boxShadow: bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: warnaMenunggu.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lightbulb_outline,
                  size: 16,
                  color: warnaMenunggu,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Agar cepat ditangani',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: teksUtama,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < _tips.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isianLatar,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: teksSekunder,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _tips[i],
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: teksSekunder,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris status: titik warna, nama, batang tipis, lalu jumlahnya.
class _BarisStatus extends StatelessWidget {
  const _BarisStatus({
    required this.label,
    required this.nilai,
    required this.total,
    required this.warna,
    required this.ikon,
  });

  final String label;
  final int nilai;
  final int total;
  final Color warna;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    final double porsi = total <= 0 ? 0 : (nilai / total).clamp(0.0, 1.0);

    return Row(
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: warna.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(ikon, size: 15, color: warna),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: teksSekunder,
                ),
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: porsi,
                  minHeight: 4,
                  backgroundColor: const Color(0xFFEFF1F6),
                  valueColor: AlwaysStoppedAnimation<Color>(warna),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$nilai',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: warna,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }
}

/// Empat kartu ringkasan untuk layar yang belum cukup lebar untuk susunan
/// dua kolom. Di layar sempit disusun dua per baris supaya angkanya tetap
/// terbaca, bukan diperkecil sampai tidak terbaca.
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
        boxShadow: bayanganKartu,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, size: 19, color: warna),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AngkaBerjalan(
                  nilai: nilai,
                  gaya: TextStyle(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: warna,
                    letterSpacing: -0.6,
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
        boxShadow: bayanganKartu,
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

        // Kepala halaman sengaja polos tanpa foto gedung: maroon bergradien
        // dengan garis lengkung samar di sudut kanan. Foto membuat banner
        // terasa berat dan teks putih di atasnya sulit dibaca, sedangkan
        // bentuk abstrak memberi kedalaman tanpa mengganggu tulisan.
        const double lebarTeks = 480;

        return Container(
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            gradient: gradienMaroon,
            borderRadius: BorderRadius.circular(radiusHero),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: maroon.withValues(alpha: 0.24),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: <Widget>[
              // Hiasan abstrak: tiga lingkaran cahaya tipis di sudut kanan
              // dan satu garis busur. Semuanya putih beralfa sangat rendah,
              // jadi tidak menambah warna baru pada palet — hanya memberi
              // kesan bidang yang punya kedalaman.
              Positioned(
                right: -70,
                top: -90,
                child: _Lingkaran(ukuran: 260, alfa: 0.05),
              ),
              Positioned(
                right: 60,
                bottom: -120,
                child: _Lingkaran(ukuran: 220, alfa: 0.04),
              ),
              Positioned(
                right: -40,
                bottom: -60,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: const Size(240, 240),
                    painter: _BusurAbstrak(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 13, 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person_outline,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Flexible + elipsis: chip ini mengikuti panjang
                          // nama, dan nama mahasiswa bisa sangat panjang.
                          // Tanpa batas, teksnya meluber keluar pil pada
                          // layar sempit. Untuk nama pendek tampilannya
                          // sama sekali tidak berubah.
                          Flexible(
                            child: Text(
                              sapaan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Ada fasilitas yang perlu diperbaiki?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: lebar < 620 ? 22 : 26,
                        height: 1.22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: lebarTeks),
                      child: Text(
                        'Laporkan kendala fasilitas kampus agar tim Sarpras '
                        'dapat segera menanganinya.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 13,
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
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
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
    return KartuAngkat(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusKartu),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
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
                      Text(
                        laporan.lokasi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: teksUtama,
                          letterSpacing: -0.2,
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

/// Lingkaran cahaya tipis untuk hiasan latar.
///
/// Warnanya putih beralfa rendah, jadi di atas gradien maroon ia hanya
/// tampak sebagai bidang yang sedikit lebih terang — bukan bentuk yang
/// menarik perhatian dari teks.
class _Lingkaran extends StatelessWidget {
  const _Lingkaran({required this.ukuran, required this.alfa});

  final double ukuran;
  final double alfa;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alfa),
        ),
      ),
    );
  }
}

/// Dua busur tipis sebagai pengganti foto pada kepala halaman.
///
/// Digambar dengan `CustomPaint`, bukan berkas gambar, supaya tetap tajam
/// di semua kerapatan piksel dan tidak menambah ukuran unduhan.
class _BusurAbstrak extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint kuas = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.10);

    final Offset pusat = Offset(size.width, size.height);
    canvas.drawCircle(pusat, size.width * 0.62, kuas);

    final Paint kuasTebal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = Colors.white.withValues(alpha: 0.045);
    canvas.drawCircle(pusat, size.width * 0.40, kuasTebal);
  }

  @override
  bool shouldRepaint(covariant _BusurAbstrak oldDelegate) => false;
}
