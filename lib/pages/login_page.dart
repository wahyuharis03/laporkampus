import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../layanan/auth_layanan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';

/// Halaman Login (H1 pada sitemap Minggu 3).
///
/// Satu halaman, dua mode: Masuk dan Daftar (materi Minggu 9 slide 14).
/// Pola form dari Minggu 7 dipakai lagi: `GlobalKey<FormState>` dan validator.
///
/// Penting: halaman ini TIDAK memanggil Navigator setelah berhasil masuk.
/// Perpindahan halaman diurus CekStatusLogin lewat authStateChanges().
///
/// Tampilan: pada layar lebar halaman dibagi dua — panel maroon berisi
/// kalimat pengantar, dan kartu formulir di sisi kanan. Pada layar sempit
/// panel itu disembunyikan dan hanya kartu yang tampil, karena kolom isian
/// lebih penting daripada hiasan.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormState> _kunciForm = GlobalKey<FormState>();
  final TextEditingController _nama = TextEditingController();
  final TextEditingController _identitas = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _ulangi = TextEditingController();

  bool _modeDaftar = false;
  bool _sedangProses = false;
  bool _lihatPassword = false;
  String? _pesanGalat;

  /// Kode asli dari Firebase, hanya ditampilkan saat mode debug supaya
  /// kode yang belum ada di tabel pesan tidak hilang tanpa jejak.
  String? _kodeGalat;

  @override
  void dispose() {
    _nama.dispose();
    _identitas.dispose();
    _password.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  /// Nama lengkap hanya diminta saat mendaftar.
  ///
  /// Sejak Minggu 10 nama ini disimpan ke `users/{uid}` dan dipakai Beranda
  /// untuk menyapa pengguna. Tanpa kolom ini, sapaan tetap "Selamat
  /// Datang!" — gejala yang disebut materi Minggu 10.
  String? _validasiNama(String? nilai) {
    if (!_modeDaftar) return null;
    final String isi = (nilai ?? '').trim();
    if (isi.isEmpty) return 'Nama lengkap wajib diisi';
    if (isi.length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  String? _validasiIdentitas(String? nilai) {
    final String isi = (nilai ?? '').trim();
    if (isi.isEmpty) {
      return 'NIM atau email wajib diisi';
    }
    if (isi.contains('@')) {
      final bool sah = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(isi);
      return sah ? null : 'Format email belum benar';
    }
    if (isi.length < 6) {
      return 'NIM minimal 6 karakter';
    }
    return null;
  }

  String? _validasiPassword(String? nilai) {
    final String isi = nilai ?? '';
    if (isi.isEmpty) {
      return 'Password wajib diisi';
    }
    if (isi.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  String? _validasiUlangi(String? nilai) {
    if (!_modeDaftar) {
      return null;
    }
    if ((nilai ?? '').isEmpty) {
      return 'Ulangi password wajib diisi';
    }
    if (nilai != _password.text) {
      return 'Password tidak sama';
    }
    return null;
  }

  Future<void> _kirim() async {
    setState(() {
      _pesanGalat = null;
      _kodeGalat = null;
    });

    if (!(_kunciForm.currentState?.validate() ?? false)) {
      return;
    }

    // Diambil sebelum await: setelah akun terbentuk, CekStatusLogin bisa
    // langsung mengganti halaman sehingga context di sini tidak terpasang.
    final LingkupData lingkup = LingkupData.of(context);
    final LayananData layanan = lingkup.layanan;
    final AuthLayanan auth = lingkup.auth;
    final String namaBaru = _nama.text.trim();
    final String identitasDiketik = _identitas.text.trim();

    // Messenger akar, bukan milik halaman ini. Setelah pendaftaran berhasil
    // halaman login langsung diganti Beranda, sehingga SnackBar pada Scaffold
    // lama ikut hilang sebelum sempat terbaca.
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);

    setState(() => _sedangProses = true);
    try {
      if (_modeDaftar) {
        await auth.daftar(
          identitas: _identitas.text,
          password: _password.text,
        );

        // Profil ditulis setelah akun terbentuk. Aturan keamanan `users`
        // hanya mengizinkan pemiliknya menulis, dan saat ini pengguna
        // sudah masuk, jadi uid-nya tersedia.
        //
        // Kegagalan di sini sengaja TIDAK ikut ditangkap blok GalatAuth
        // di bawah. Akunnya sudah jadi dan pengguna sudah masuk; yang gagal
        // hanya penyimpanan nama. Kalau digabung, pesannya berbunyi seolah
        // pendaftaran gagal padahal akunnya ada — lalu percobaan ulang
        // ditolak dengan email-already-in-use dan pengguna bingung.
        final PenggunaAuth? baru = auth.penggunaAktif;
        if (baru != null) {
          try {
            await layanan.simpanNamaPengguna(uid: baru.uid, nama: namaBaru);
          } catch (e) {
            pesan.showSnackBar(
              SnackBar(
                content: Text(
                  'Akun dibuat, tetapi nama gagal disimpan. '
                  '${pesanDariGalat(e)}',
                ),
                backgroundColor: warnaGalat,
              ),
            );
          }
        }
      } else {
        await auth.masuk(
          identitas: identitasDiketik,
          password: _password.text,
        );

        // Materi Minggu 10 menyebut "keluar lalu masuk kembali" sebagai cara
        // membuat dokumen users. Itu hanya benar bila halaman masuk ikut
        // menyiapkannya — di sinilah tempatnya.
        await _siapkanProfil(layanan, auth, pesan, identitasDiketik);
      }
      // Tidak ada Navigator di sini: CekStatusLogin yang memindahkan halaman.
    } on GalatAuth catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanGalat = pesanDariKode(e.kode);
        _kodeGalat = e.kode;
      });
    } finally {
      if (mounted) {
        setState(() => _sedangProses = false);
      }
    }
  }

  /// Membuat dokumen `users/{uid}` bila belum ada.
  ///
  /// Nama asli tidak diminta lagi saat masuk, jadi yang dipakai adalah nama
  /// tampilan akun bila ada, atau identitas yang baru diketik (NIM). Nama
  /// yang sudah tersimpan tidak pernah ditimpa: itulah sebabnya keberadaan
  /// dokumen diperiksa lebih dulu, bukan langsung ditulis.
  Future<void> _siapkanProfil(
    LayananData layanan,
    AuthLayanan auth,
    ScaffoldMessengerState pesan,
    String identitas,
  ) async {
    final PenggunaAuth? pengguna = auth.penggunaAktif;
    if (pengguna == null) return;

    try {
      final String? tersimpan = await layanan.ambilNamaPengguna(pengguna.uid);
      if (tersimpan != null) return;

      await layanan.simpanNamaPengguna(
        uid: pengguna.uid,
        nama: namaCadanganProfil(
          namaTampilan: pengguna.namaTampilan,
          identitas: identitas,
          email: pengguna.email,
        ),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(
            'Masuk berhasil, tetapi profil gagal disiapkan. '
            '${pesanDariGalat(e)}',
          ),
          backgroundColor: warnaGalat,
        ),
      );
    }
  }

  void _gantiMode() {
    setState(() {
      _modeDaftar = !_modeDaftar;
      _pesanGalat = null;
      _ulangi.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final String labelTombol = _modeDaftar ? 'Daftar' : 'Masuk';
    final bool layarLebar = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: Colors.white,
      body: layarLebar
          ? Row(
              children: <Widget>[
                const Expanded(flex: 5, child: _PanelMerek()),
                Expanded(
                  flex: 6,
                  child: Container(
                    color: latarHalaman,
                    child: SafeArea(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: jarakBesar,
                          ),
                          child: _kartuForm(labelTombol),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : _TataLetakPonsel(kartu: _kartuForm(labelTombol)),
    );
  }

  /// Kartu putih berisi formulir. Dipakai di kedua tata letak.
  Widget _kartuForm(String labelTombol) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: bayanganKartu,
      ),
      child: Form(
        key: _kunciForm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: gradienMaroon,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: maroon.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.account_balance_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'LaporKampus',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: teksUtama,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Laporkan kerusakan fasilitas kampus dengan mudah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: teksSekunder,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _modeDaftar ? 'Buat akun baru' : 'Masuk ke akun Anda',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: teksUtama,
              ),
            ),
            const SizedBox(height: 18),
            if (_modeDaftar) ...<Widget>[
              const _LabelKolom('Nama lengkap'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nama,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: _validasiNama,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Wahyu Hari Santosa',
                  prefixIcon: Icon(Icons.badge_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const _LabelKolom('NIM atau email'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _identitas,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              validator: _validasiIdentitas,
              decoration: const InputDecoration(
                hintText: 'Masukkan NIM atau email',
                prefixIcon: Icon(Icons.person_outline, size: 20),
              ),
            ),
            const SizedBox(height: 16),
            const _LabelKolom('Password'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _password,
              obscureText: !_lihatPassword,
              textInputAction:
                  _modeDaftar ? TextInputAction.next : TextInputAction.done,
              validator: _validasiPassword,
              onFieldSubmitted: (_) {
                if (!_modeDaftar) {
                  _kirim();
                }
              },
              decoration: InputDecoration(
                hintText: 'Minimal 6 karakter',
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                suffixIcon: IconButton(
                  tooltip: _lihatPassword
                      ? 'Sembunyikan password'
                      : 'Tampilkan password',
                  icon: Icon(
                    _lihatPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() => _lihatPassword = !_lihatPassword);
                  },
                ),
              ),
            ),
            if (_modeDaftar) ...<Widget>[
              const SizedBox(height: 16),
              const _LabelKolom('Ulangi password'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _ulangi,
                obscureText: !_lihatPassword,
                textInputAction: TextInputAction.done,
                validator: _validasiUlangi,
                onFieldSubmitted: (_) => _kirim(),
                decoration: const InputDecoration(
                  hintText: 'Ketik ulang password',
                  prefixIcon: Icon(Icons.lock_reset_outlined, size: 20),
                ),
              ),
            ],
            if (_pesanGalat != null) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: warnaGalat.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(radiusIsian),
                  border: Border.all(
                    color: warnaGalat.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: warnaGalat,
                    ),
                    const SizedBox(width: jarakKecil),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _pesanGalat!,
                            style: const TextStyle(
                              color: warnaGalat,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          if (kDebugMode && _kodeGalat != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'kode: $_kodeGalat',
                                style: const TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11,
                                  fontFamily: 'monospace',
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
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _sedangProses ? null : _kirim,
                child: _sedangProses
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(labelTombol),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: _sedangProses ? null : _gantiMode,
              child: Text(
                _modeDaftar
                    ? 'Sudah punya akun? Masuk'
                    : 'Belum punya akun? Daftar',
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Gunakan NIM atau email yang terdaftar.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: teksSekunder),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label kecil di atas kolom isian. Dipisah dari `InputDecoration` supaya
/// jarak antar kolom tetap sama di semua mode.
class _LabelKolom extends StatelessWidget {
  const _LabelKolom(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Text(
      teks,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: teksUtama,
      ),
    );
  }
}

/// Panel maroon di sisi kiri layar lebar.
class _PanelMerek extends StatelessWidget {
  const _PanelMerek();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: gradienMaroon),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: <Widget>[
          // Latar abstrak, bukan foto gedung. Foto membuat teks putih di
          // atasnya sulit dibaca dan terasa berat; bentuk geometris tipis
          // memberi kedalaman tanpa menyaingi tulisan.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _LatarAbstrak()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 52,
              vertical: 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_outlined,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(height: 34),
                const Text(
                  'Fasilitas Kampus\nLebih Baik,\nDimulai dari Laporanmu',
                  style: TextStyle(
                    fontSize: 34,
                    height: 1.28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Text(
                    'Laporkan kerusakan fasilitas kampus dengan mudah, '
                    'cepat, dan transparan.',
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.7,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                // Nama universitas dulu hanya terbaca dari papan nama pada
                // foto. Sejak foto diganti latar abstrak, nama itu tidak
                // muncul lagi di panel, jadi ditulis sebagai teks biasa
                // dengan bobot ringan supaya tidak menyaingi judul.
                Text(
                  'Universitas Stikubank',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Container(
                      width: 54,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 8,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 8,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar abstrak panel kiri: lingkaran cahaya dan busur tipis.
///
/// Digambar dengan `CustomPaint` supaya tidak perlu berkas gambar —
/// ukurannya tetap kecil dan tajam di layar berkerapatan tinggi.
class _LatarAbstrak extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Lingkaran cahaya: dua bidang putih beralfa sangat rendah, satu di
    // sudut kanan atas dan satu di kiri bawah, meniru cahaya ruangan.
    final Paint cahaya = Paint()..color = Colors.white.withValues(alpha: 0.06);
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.shortestSide * 0.55,
      cahaya,
    );
    final Paint cahayaKedua = Paint()
      ..color = Colors.white.withValues(alpha: 0.045);
    canvas.drawCircle(
      Offset(size.width * 0.06, size.height * 0.94),
      size.shortestSide * 0.62,
      cahayaKedua,
    );

    // Busur konsentris di kanan bawah. Ketebalannya berbeda supaya terlihat
    // seperti lapisan, bukan garis tunggal yang tersesat.
    final Offset pusat = Offset(size.width * 1.02, size.height * 0.96);
    final Paint garisTipis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.12);
    final Paint garisTebal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = Colors.white.withValues(alpha: 0.05);

    canvas.drawCircle(pusat, size.shortestSide * 0.42, garisTipis);
    canvas.drawCircle(pusat, size.shortestSide * 0.60, garisTebal);
    canvas.drawCircle(pusat, size.shortestSide * 0.80, garisTipis);

    // Jaring titik halus di kiri atas. Rapat, tetapi alfanya rendah
    // sehingga dari jauh hanya terbaca sebagai tekstur.
    final Paint titik = Paint()..color = Colors.white.withValues(alpha: 0.14);
    const double jarak = 26;
    for (double x = 34; x < size.width * 0.42; x += jarak) {
      for (double y = 40; y < size.height * 0.40; y += jarak) {
        // Semakin jauh dari sudut, semakin samar — supaya jaringnya luntur
        // ke dalam gradien, bukan berhenti dengan tepi yang keras.
        final double alfa =
            (1 - (x / (size.width * 0.42)) * 0.75) * (1 - (y / (size.height * 0.40)) * 0.6);
        titik.color = Colors.white.withValues(alpha: 0.16 * alfa);
        canvas.drawCircle(Offset(x, y), 1.3, titik);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LatarAbstrak oldDelegate) => false;
}

/// Tata letak ponsel: pita maroon di atas, kartu putih yang naik menimpa
/// pita itu.
///
/// Pola ini membuat halaman terasa seperti aplikasi modern — kepala berwarna
/// sebagai identitas, kartu sebagai tempat bekerja — dan menghindari kesan
/// "form melayang di tengah warna" yang datar. Judul di pita tetap ada
/// supaya pengguna tahu sedang membuka aplikasi apa sebelum kartunya
/// terbaca.
class _TataLetakPonsel extends StatelessWidget {
  const _TataLetakPonsel({required this.kartu});

  final Widget kartu;

  @override
  Widget build(BuildContext context) {
    final double lebar = MediaQuery.sizeOf(context).width;
    final double tinggiPita = lebar < 380 ? 216 : 236;

    return ColoredBox(
      color: latarHalaman,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: tinggiPita,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: gradienMaroon),
                  ),
                  IgnorePointer(
                    child: CustomPaint(painter: _LatarAbstrak()),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Hanya lambang, tanpa tulisan "LaporKampus".
                          // Nama aplikasi sudah ditulis besar di kartu tepat
                          // di bawahnya; mengulangnya dua kali dalam satu
                          // layar ponsel hanya membuat ruang terbuang.
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: const Icon(
                              Icons.account_balance_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Selamat datang',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Masuk untuk melaporkan kerusakan\nfasilitas kampus.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13.5,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Kartu ditarik naik 26 px supaya menimpa tepi pita. Tanpa
            // tarikan ini keduanya bertemu dengan garis lurus yang kaku.
            Transform.translate(
              offset: const Offset(0, -26),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                child: kartu,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
