import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'beranda_page.dart';
import 'laporan_saya_page.dart';

/// Kerangka navigasi utama (StatefulWidget karena menyimpan menu aktif).
///
/// Mobile: NavigationBar di bawah. Lebar >= 600 px: NavigationRail di kiri,
/// mengikuti rancangan navigasi Minggu 3 yang menetapkan menu yang sama
/// untuk ponsel dan web.
///
/// Sejak halaman ini didesain ulang, rail memakai latar maroon dan tampil
/// dalam bentuk extended (ikon + label sejajar). Yang berubah hanya
/// tampilannya: jenis widgetnya tetap NavigationRail, sehingga aturan
/// navigasi dan widget test lama tetap berlaku.
///
/// UID diterima lewat konstruktor, bukan dibaca dari InheritedWidget.
/// Alasannya: halaman hasil Navigator.push (Form dan Detail) berada di rute
/// saudara, jadi tidak mewarisi lingkup yang dipasang di dalam `home`.
/// Dengan meneruskan UID sebagai parameter, semua halaman mendapat nilai
/// yang sama tanpa bergantung pada posisi widget di pohon.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({
    super.key,
    required this.uid,
    this.indeksAwal = 0,
    this.kataKunciAwal = '',
  });

  final String uid;

  /// Menu yang terbuka saat halaman ini pertama tampil. Bawaannya Beranda.
  /// Dipakai pratinjau untuk membuka Laporan Saya langsung tanpa menekan
  /// menu lebih dulu.
  final int indeksAwal;

  /// Kata kunci awal untuk Laporan Saya. Diteruskan apa adanya; lihat
  /// [LaporanSayaPage.kataKunciAwal]. Dipakai pratinjau bersama [indeksAwal].
  final String kataKunciAwal;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  late int _indeks = widget.indeksAwal;

  static const List<NavigationDestination> _tujuan = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Beranda',
    ),
    NavigationDestination(
      icon: Icon(Icons.assignment_outlined),
      selectedIcon: Icon(Icons.assignment_rounded),
      label: 'Laporan Saya',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool layarLebar = MediaQuery.sizeOf(context).width >= 600;

    // Dua tujuan utama sesuai rancangan navigasi Minggu 3:
    // Beranda lalu Laporan Saya, dengan urutan yang sama di mobile dan web.
    final String uid = widget.uid;
    final List<Widget> halaman = <Widget>[
      BerandaPage(uid: uid),
      LaporanSayaPage(uid: uid, kataKunciAwal: widget.kataKunciAwal),
    ];

    if (layarLebar) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              width: lebarRail,
              decoration: const BoxDecoration(gradient: gradienRail),
              // Sejak tombol Keluar dipindah ke AppBar (di kiri logo profil),
              // rail tidak lagi memuat tombol apa pun di dasarnya. Stack
              // tetap dipakai untuk lapisan cahaya di sudut atas.
              child: Stack(
                children: <Widget>[
                  // Cahaya lembut di sudut atas. Tanpa ini rail terlihat
                  // seperti bidang cat rata; dengan ini panelnya terasa
                  // punya kedalaman tanpa menambah warna baru.
                  const Positioned(
                    left: -60,
                    top: -80,
                    width: 260,
                    height: 260,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: <Color>[
                              Color(0x1FFFFFFF),
                              Color(0x00FFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  NavigationRail(
                    backgroundColor: Colors.transparent,
                    extended: true,
                    minExtendedWidth: lebarRail,
                    selectedIndex: _indeks,
                    onDestinationSelected: (int indeks) {
                      setState(() => _indeks = indeks);
                    },
                    leading: const _MerekRail(),
                    destinations: const <NavigationRailDestination>[
                      NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: Text('Beranda'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.assignment_outlined),
                        selectedIcon: Icon(Icons.assignment_rounded),
                        label: Text('Laporan Saya'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: halaman[_indeks]),
          ],
        ),
      );
    }

    return Scaffold(
      body: halaman[_indeks],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeks,
        onDestinationSelected: (int indeks) {
          setState(() => _indeks = indeks);
        },
        destinations: _tujuan,
      ),
    );
  }
}

/// Identitas aplikasi di puncak rail.
///
/// Lebarnya dibatasi 190 px supaya tidak melewati lebar rail (248 px) dan
/// tidak memicu luapan tata letak.
class _MerekRail extends StatelessWidget {
  const _MerekRail();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
      child: SizedBox(
        width: 190,
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0x33FFFFFF), Color(0x14FFFFFF)],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20),
                ),
              ),
              child: const Icon(
                Icons.account_balance_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'LaporKampus',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Sarpras Kampus',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 11,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
