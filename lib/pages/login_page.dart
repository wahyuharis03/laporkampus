import 'package:firebase_auth/firebase_auth.dart';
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
    final LayananData layanan = LingkupData.of(context).layanan;
    final String namaBaru = _nama.text.trim();
    final String identitasDiketik = _identitas.text.trim();

    // Messenger akar, bukan milik halaman ini. Setelah pendaftaran berhasil
    // halaman login langsung diganti Beranda, sehingga SnackBar pada Scaffold
    // lama ikut hilang sebelum sempat terbaca.
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);

    setState(() => _sedangProses = true);
    try {
      if (_modeDaftar) {
        await AuthLayanan.daftar(
          identitas: _identitas.text,
          password: _password.text,
        );

        // Profil ditulis setelah akun terbentuk. Aturan keamanan `users`
        // hanya mengizinkan pemiliknya menulis, dan saat ini pengguna
        // sudah masuk, jadi uid-nya tersedia.
        //
        // Kegagalan di sini sengaja TIDAK ikut ditangkap blok FirebaseAuth
        // di bawah. Akunnya sudah jadi dan pengguna sudah masuk; yang gagal
        // hanya penyimpanan nama. Kalau digabung, pesannya berbunyi seolah
        // pendaftaran gagal padahal akunnya ada — lalu percobaan ulang
        // ditolak dengan email-already-in-use dan pengguna bingung.
        final User? baru = AuthLayanan.penggunaAktif;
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
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } else {
        await AuthLayanan.masuk(
          identitas: identitasDiketik,
          password: _password.text,
        );

        // Materi Minggu 10 menyebut "keluar lalu masuk kembali" sebagai cara
        // membuat dokumen users. Itu hanya benar bila halaman masuk ikut
        // menyiapkannya — di sinilah tempatnya.
        await _siapkanProfil(layanan, pesan, identitasDiketik);
      }
      // Tidak ada Navigator di sini: CekStatusLogin yang memindahkan halaman.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanGalat = pesanDariKode(e.code);
        _kodeGalat = e.code;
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
    ScaffoldMessengerState pesan,
    String identitas,
  ) async {
    final User? pengguna = AuthLayanan.penggunaAktif;
    if (pengguna == null) return;

    try {
      final String? tersimpan = await layanan.ambilNamaPengguna(pengguna.uid);
      if (tersimpan != null) return;

      await layanan.simpanNamaPengguna(
        uid: pengguna.uid,
        nama: _namaCadangan(pengguna, identitas),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(
            'Masuk berhasil, tetapi profil gagal disiapkan. '
            '${pesanDariGalat(e)}',
          ),
          backgroundColor: warnaGalat,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _namaCadangan(User pengguna, String identitas) {
    final String tampilan = (pengguna.displayName ?? '').trim();
    if (tampilan.isNotEmpty) return tampilan;

    final String diketik = identitas.trim();
    if (diketik.isNotEmpty) return diketik;

    final String email = pengguna.email ?? '';
    final int posisi = email.indexOf('@');
    return posisi > 0 ? email.substring(0, posisi) : 'Pengguna';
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(jarakBesar),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: _kunciForm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: jarakBesar),

                    const Center(
                      child: Column(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: maroon,
                            child: Icon(
                              Icons.account_balance_outlined,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          SizedBox(height: 18),
                          Text(
                            'LaporKampus',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                              color: teksUtama,
                            ),
                          ),
                          SizedBox(height: jarakKecil),
                          Text(
                            'Laporkan kerusakan fasilitas kampus '
                            'dengan mudah.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: teksSekunder,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    Text(
                      _modeDaftar ? 'Buat akun baru' : 'Masuk ke akun Anda',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: teksUtama,
                      ),
                    ),

                    const SizedBox(height: 22),

                    if (_modeDaftar) ...<Widget>[
                      const Text(
                        'Nama lengkap',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: teksUtama,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _nama,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        validator: _validasiNama,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Wahyu Hari Santosa',
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    const Text(
                      'NIM atau email',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: teksUtama,
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextFormField(
                      controller: _identitas,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      validator: _validasiIdentitas,
                      decoration: const InputDecoration(
                        hintText: 'Masukkan NIM atau email',
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Password',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: teksUtama,
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextFormField(
                      controller: _password,
                      obscureText: !_lihatPassword,
                      textInputAction: _modeDaftar
                          ? TextInputAction.next
                          : TextInputAction.done,
                      validator: _validasiPassword,
                      onFieldSubmitted: (_) {
                        if (!_modeDaftar) {
                          _kirim();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Minimal 6 karakter',
                        suffixIcon: IconButton(
                          tooltip: _lihatPassword
                              ? 'Sembunyikan password'
                              : 'Tampilkan password',
                          icon: Icon(
                            _lihatPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() => _lihatPassword = !_lihatPassword);
                          },
                        ),
                      ),
                    ),

                    if (_modeDaftar) ...<Widget>[
                      const SizedBox(height: 22),
                      const Text(
                        'Ulangi password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: teksUtama,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _ulangi,
                        obscureText: !_lihatPassword,
                        textInputAction: TextInputAction.done,
                        validator: _validasiUlangi,
                        onFieldSubmitted: (_) => _kirim(),
                        decoration: const InputDecoration(
                          hintText: 'Ketik ulang password',
                        ),
                      ),
                    ],

                    if (_pesanGalat != null) ...<Widget>[
                      const SizedBox(height: jarakSedang),
                      Row(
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
                    ],

                    const SizedBox(height: 26),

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
                            : Text(labelTombol),
                      ),
                    ),

                    const SizedBox(height: jarakKecil),

                    TextButton(
                      onPressed: _sedangProses ? null : _gantiMode,
                      child: Text(
                        _modeDaftar
                            ? 'Sudah punya akun? Masuk'
                            : 'Belum punya akun? Daftar',
                      ),
                    ),

                    const Text(
                      'Gunakan NIM atau email yang terdaftar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: teksSekunder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
