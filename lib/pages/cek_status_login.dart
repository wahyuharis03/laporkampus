import 'package:flutter/material.dart';

import '../layanan/auth_layanan.dart';
import '../layanan/lingkup_data.dart';
import '../theme/app_theme.dart';
import 'gerbang_peran.dart';
import 'login_page.dart';

/// Gerbang status login (materi Minggu 9 slide 17).
///
/// Halaman ini menjadi `home` aplikasi. Ia mendengarkan `statusLogin` dan
/// memilih halaman yang sesuai, sehingga tidak ada Navigator setelah login
/// berhasil. Efek sampingnya: sesi bertahan saat halaman di-refresh.
///
/// Sejak Minggu 10 halaman ini juga meneruskan UID pengguna ke halaman
/// berikutnya, supaya Beranda dan Laporan Saya dapat menyaring dokumen
/// miliknya sendiri.
///
/// Sejak celah autentikasi ditutup, halaman ini tidak lagi mengenal tipe
/// `User` milik Firebase — hanya [PenggunaAuth] dari lapisan layanan.
///
/// Sejak Minggu 15 tujuannya bukan lagi [HalamanUtama] melainkan
/// [GerbangPeran]. Pemisahan itu disengaja: halaman ini hanya menjawab
/// "sudah masuk atau belum", sedangkan "sebagai apa" dijawab gerbang peran.
/// Menggabungkan keduanya akan membuat satu widget menangani dua pertanyaan
/// sekaligus, dan keduanya jadi sulit diuji sendiri-sendiri.
class CekStatusLogin extends StatelessWidget {
  const CekStatusLogin({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PenggunaAuth?>(
      stream: LingkupData.of(context).auth.statusLogin,
      builder: (BuildContext context, AsyncSnapshot<PenggunaAuth?> snapshot) {
        // Keadaan menunggu: stream belum mengirim nilai pertama.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(color: maroon),
            ),
          );
        }

        final PenggunaAuth? pengguna = snapshot.data;
        if (pengguna != null) {
          return GerbangPeran(uid: pengguna.uid);
        }

        return const LoginPage();
      },
    );
  }
}
