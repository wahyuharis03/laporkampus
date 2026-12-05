import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Kumpulan animasi kecil yang dipakai berulang di halaman.
///
/// Semua animasi di sini **berhingga**: tidak ada yang mengulang terus
/// menerus. Itu bukan sekadar soal rasa, tetapi syarat teknis — widget test
/// memakai `pumpAndSettle()`, dan animasi yang berulang tanpa henti membuat
/// fungsi itu menunggu selamanya sampai batas waktunya habis.

/// Memunculkan isi dengan geser sedikit ke atas sambil muncul perlahan.
///
/// [indeks] dipakai untuk membuat urutan: kartu pertama muncul lebih dulu,
/// kartu berikutnya menyusul. Jeda sengaja dibatasi supaya halaman tidak
/// terasa lambat ketika isinya banyak.
class Muncul extends StatefulWidget {
  const Muncul({
    super.key,
    required this.child,
    this.indeks = 0,
    this.jarak = 14,
    this.durasi = const Duration(milliseconds: 420),
  });

  final Widget child;
  final int indeks;

  /// Jarak geser awal dalam piksel logis.
  final double jarak;
  final Duration durasi;

  @override
  State<Muncul> createState() => _MunculState();
}

class _MunculState extends State<Muncul>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kendali;
  late final Animation<double> _gerak;
  bool _sudahDiatur = false;

  @override
  void initState() {
    super.initState();
    _kendali = AnimationController(vsync: this, duration: widget.durasi);
    _gerak = CurvedAnimation(
      parent: _kendali,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sudahDiatur) return;
    _sudahDiatur = true;

    // Pengguna yang meminta animasi dikurangi (pengaturan aksesibilitas
    // sistem) langsung melihat isi akhir. Ini juga membuat tangkapan layar
    // untuk dokumentasi tidak perlu menebak kapan animasi selesai.
    final bool kurangiGerak =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (kurangiGerak) {
      _kendali.value = 1;
      return;
    }

    // Jeda bertahap, paling lama 240 ms supaya tidak terasa menunggu.
    final int jeda = (widget.indeks * 70).clamp(0, 240);
    if (jeda == 0) {
      _kendali.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: jeda), () {
        if (mounted) _kendali.forward();
      });
    }
  }

  @override
  void dispose() {
    _kendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _gerak,
      // child tidak ikut dibangun ulang setiap frame, hanya dibungkus.
      child: widget.child,
      builder: (BuildContext context, Widget? anak) {
        return Opacity(
          opacity: _gerak.value,
          child: Transform.translate(
            offset: Offset(0, widget.jarak * (1 - _gerak.value)),
            child: anak,
          ),
        );
      },
    );
  }
}

/// Angka yang naik dari nol ke nilai akhir.
///
/// Dipakai pada kartu ringkasan. Tujuannya bukan hiasan: mata jadi
/// memperhatikan angka yang berubah, sehingga jumlah laporan lebih mudah
/// ditangkap daripada angka yang langsung muncul.
class AngkaBerjalan extends StatelessWidget {
  const AngkaBerjalan({
    super.key,
    required this.nilai,
    required this.gaya,
    this.durasi = const Duration(milliseconds: 700),
  });

  final int nilai;
  final TextStyle gaya;
  final Duration durasi;

  @override
  Widget build(BuildContext context) {
    final TextStyle gayaTeks = gaya;
    final bool kurangiGerak =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (kurangiGerak) {
      return Text(nilai.toString(), maxLines: 1, style: gayaTeks);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: nilai.toDouble()),
      duration: durasi,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double angka, Widget? _) {
        return Text(
          angka.round().toString(),
          maxLines: 1,
          style: gayaTeks,
        );
      },
    );
  }
}

/// Membungkus kartu agar sedikit terangkat saat kursor melewatinya.
///
/// Hanya berlaku pada perangkat berpenunjuk (mouse). Di layar sentuh tidak
/// ada keadaan hover, jadi kartunya diam seperti biasa.
class KartuAngkat extends StatefulWidget {
  const KartuAngkat({
    super.key,
    required this.child,
    this.radius = radiusKartu,
    this.naik = 3,
  });

  final Widget child;
  final double radius;

  /// Berapa piksel kartu naik saat disorot.
  final double naik;

  @override
  State<KartuAngkat> createState() => _KartuAngkatState();
}

class _KartuAngkatState extends State<KartuAngkat> {
  bool _sorot = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _sorot = true),
      onExit: (_) => setState(() => _sorot = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          0,
          _sorot ? -widget.naik : 0,
          0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: _sorot ? bayanganAngkat : bayanganKartu,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Kerangka isi saat data belum tiba.
///
/// Sengaja tidak berkilau (shimmer). Kilau berjalan terus menerus dan akan
/// membuat `pumpAndSettle()` pada widget test menggantung. Blok abu-abu
/// diam sudah cukup memberi kesan "sedang dimuat".
class KerangkaMuat extends StatelessWidget {
  const KerangkaMuat({
    super.key,
    this.tinggi = 74,
    this.banyak = 3,
    this.radius = radiusKartu,
  });

  final double tinggi;
  final int banyak;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int i = 0; i < banyak; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          Container(
            height: tinggi,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: bayanganKartu,
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEFF4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      FractionallySizedBox(
                        widthFactor: 0.45,
                        child: Container(
                          height: 11,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDEFF4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.28,
                        child: Container(
                          height: 9,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F8),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
