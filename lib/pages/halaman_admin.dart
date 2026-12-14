import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'admin/kelola_ruang_page.dart';
import 'admin/persetujuan_page.dart';
import 'admin/ringkasan_bisnis_page.dart';

/// Kerangka navigasi pengelola.
///
/// Bentuknya sengaja mengikuti [HalamanUtama]: NavigationBar di ponsel,
/// NavigationRail di layar lebar. Yang berbeda hanya isinya — tiga layar
/// pengelola, bukan dua layar pemohon. Memakai pola yang sama berarti
/// pengguna yang pernah memakai aplikasi ini sebagai pemohon sudah tahu
/// cara berpindah halaman.
///
/// Ini lapis pertama RBAC. Ia hanya menentukan apa yang **terlihat**;
/// larangan sebenarnya ada di layanan dan di `firestore.rules`, karena
/// lapisan ini bisa dilewati siapa pun yang memanggil Firestore langsung.
class HalamanAdmin extends StatefulWidget {
  const HalamanAdmin({
    super.key,
    required this.uid,
    this.nama = '',
    this.indeksAwal = 0,
  });

  final String uid;

  /// Nama pengelola, dipakai sebagai keterangan di rail.
  final String nama;

  /// Menu yang terbuka pertama kali. Dipakai pratinjau dan pengujian.
  final int indeksAwal;

  @override
  State<HalamanAdmin> createState() => _HalamanAdminState();
}

class _HalamanAdminState extends State<HalamanAdmin> {
  late int _indeks = widget.indeksAwal;

  static const List<NavigationDestination> _tujuan = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights_rounded),
      label: 'Ringkasan',
    ),
    NavigationDestination(
      icon: Icon(Icons.fact_check_outlined),
      selectedIcon: Icon(Icons.fact_check_rounded),
      label: 'Persetujuan',
    ),
    NavigationDestination(
      icon: Icon(Icons.meeting_room_outlined),
      selectedIcon: Icon(Icons.meeting_room_rounded),
      label: 'Ruang',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool layarLebar = MediaQuery.sizeOf(context).width >= 600;
    final String uid = widget.uid;

    final List<Widget> halaman = <Widget>[
      RingkasanBisnisPage(uid: uid),
      PersetujuanPage(uid: uid),
      KelolaRuangPage(uid: uid),
    ];

    if (layarLebar) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              width: lebarRail,
              decoration: const BoxDecoration(gradient: gradienRail),
              child: NavigationRail(
                backgroundColor: Colors.transparent,
                extended: true,
                minExtendedWidth: lebarRail,
                selectedIndex: _indeks,
                onDestinationSelected: (int indeks) {
                  setState(() => _indeks = indeks);
                },
                leading: _MerekRailAdmin(nama: widget.nama),
                destinations: const <NavigationRailDestination>[
                  NavigationRailDestination(
                    icon: Icon(Icons.insights_outlined),
                    selectedIcon: Icon(Icons.insights_rounded),
                    label: Text('Ringkasan'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.fact_check_outlined),
                    selectedIcon: Icon(Icons.fact_check_rounded),
                    label: Text('Persetujuan'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.meeting_room_outlined),
                    selectedIcon: Icon(Icons.meeting_room_rounded),
                    label: Text('Ruang'),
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

/// Identitas pengelola di puncak rail.
///
/// Label "Pengelola" ditulis terpisah dari nama aplikasi supaya pengguna
/// tahu ia sedang memakai antarmuka yang berbeda dari pemohon — kalau tidak,
/// perpindahan tampilan setelah peran berubah akan terasa seperti bug.
class _MerekRailAdmin extends StatelessWidget {
  const _MerekRailAdmin({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context) {
    final String keterangan = nama.trim().isEmpty ? 'Pengelola' : nama.trim();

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
                Icons.admin_panel_settings_outlined,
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
                    'Pengelola',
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
                    keterangan,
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
