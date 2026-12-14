import 'package:flutter/material.dart';

import '../../layanan/lingkup_data.dart';
import '../../theme/app_theme.dart';

/// Bilah atas yang dipakai bersama oleh ketiga layar pengelola.
///
/// Dibuat satu tempat, bukan disalin tiga kali, karena tombol Keluar dan
/// logo profil harus berperilaku sama di semua layar. Kalau salah satu
/// layar lupa memasangnya, pengguna terjebak di sana tanpa cara keluar.
///
/// Lebar konten diterima sebagai parameter supaya judulnya sejajar dengan
/// isi halaman yang bersangkutan — tiga layar itu punya lebar kolom yang
/// berbeda-beda.
class BilahAdmin extends StatelessWidget implements PreferredSizeWidget {
  const BilahAdmin({
    super.key,
    required this.judul,
    required this.lebarKonten,
  });

  final String judul;
  final double lebarKonten;

  @override
  Size get preferredSize => const Size.fromHeight(kBarAppBar);

  @override
  Widget build(BuildContext context) {
    // Layar ini selalu hidup di dalam kerangka ber-sidebar pada layar
    // lebar, jadi lebar rail ikut diperhitungkan saat menghitung tepi
    // judul. Tanpa itu judulnya bergeser ke kanan.
    final bool adaRail = MediaQuery.sizeOf(context).width >= 600;

    return AppBar(
      title: Text(judul),
      titleSpacing: tepiJudul(context, lebarKonten, adaRail: adaRail),
      actions: <Widget>[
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
            child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 18),
          ),
        ),
      ],
    );
  }
}

/// Tinggi bilah atas. Dipakai [BilahAdmin] untuk [preferredSize].
const double kBarAppBar = 56;
