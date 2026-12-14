import 'package:flutter/material.dart';

import '../data/data_pengguna.dart';
import '../layanan/lingkup_data.dart';
import '../theme/app_theme.dart';
import 'halaman_admin.dart';
import 'halaman_utama.dart';

/// Lapis kedua RBAC: memilih antarmuka berdasarkan peran.
///
/// Materi Minggu 15 slide 6 menyebut tiga lapis keamanan — UI, layanan, dan
/// Security Rules. Ini lapis pertama yang menentukan **apa yang terlihat**.
/// Ia sengaja tidak dianggap pengaman: menyembunyikan menu tidak mencegah
/// siapa pun memanggil Firestore langsung. Karena itu `firestore.rules`
/// memeriksa peran yang sama sekali lagi.
///
/// Halaman ini menggantikan `HalamanUtama` sebagai tujuan setelah masuk.
/// Akun yang belum punya dokumen `users` diperlakukan sebagai pemohon —
/// bukan sebagai galat — karena pendaftaran menulis dokumen itu beberapa
/// saat setelah login, dan menampilkan layar galat pada detik-detik pertama
/// akan membuat pengguna mengira akunnya rusak.
class GerbangPeran extends StatefulWidget {
  const GerbangPeran({super.key, required this.uid});

  final String uid;

  @override
  State<GerbangPeran> createState() => _GerbangPeranState();
}

class _GerbangPeranState extends State<GerbangPeran> {
  Stream<Pengguna?>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Dibuat sekali, bukan di dalam build. Kalau dibuat di build, setiap
    // penggambaran ulang membuka langganan baru ke dokumen `users` dan
    // seluruh halaman berkedip (kesalahan yang sama dengan Beranda).
    _stream ??= LingkupData.of(context).layanan.streamPenggunaAktif(widget.uid);
  }

  @override
  void didUpdateWidget(GerbangPeran lama) {
    super.didUpdateWidget(lama);
    // Keluar lalu masuk dengan akun lain: langganan lama menunjuk ke
    // dokumen pengguna sebelumnya, jadi harus diganti.
    if (lama.uid != widget.uid) {
      _stream = LingkupData.of(context).layanan.streamPenggunaAktif(widget.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Pengguna?>(
      stream: _stream,
      builder: (BuildContext context, AsyncSnapshot<Pengguna?> snapshot) {
        // Hanya menunggu bila belum ada data sama sekali. Bila snapshot
        // punya data lama dan sedang menyegarkan, tampilan lama dibiarkan —
        // berpindah ke layar putar setiap kali dokumen berubah membuat
        // aplikasi terasa berkedip.
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator(color: maroon)),
          );
        }

        final Pengguna? pengguna = snapshot.data;
        if (pengguna != null && pengguna.adalahAdmin) {
          return HalamanAdmin(uid: pengguna.uid, nama: pengguna.nama);
        }

        return HalamanUtama(uid: widget.uid);
      },
    );
  }
}
