import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'layanan/auth_firebase.dart';
import 'layanan/auth_layanan.dart';
import 'layanan/layanan_data.dart';
import 'layanan/layanan_firestore.dart';
import 'layanan/lingkup_data.dart';
import 'pages/cek_status_login.dart';
import 'pages/halaman_konfigurasi.dart';
import 'theme/app_theme.dart';

/// Titik masuk aplikasi.
///
/// Firebase harus siap sebelum runApp (materi Minggu 9 slide 13):
/// main menjadi async, ensureInitialized dipanggil lebih dulu, lalu
/// initializeApp ditunggu dengan await.
///
/// Urutan itu tidak berubah. Yang ditambahkan hanya penanganan gagal:
/// bila project Firebase belum dikonfigurasi, aplikasi menampilkan
/// petunjuk perbaikan, bukan layar putih.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Berhenti lebih awal bila file konfigurasi masih berisi nilai contoh.
  // Tanpa ini formulir login tetap tampil, padahal setiap permintaan pasti
  // ditolak Firebase, dan pengguna mengira email atau sandinya yang salah.
  if (!DefaultFirebaseOptions.sudahDikonfigurasi) {
    runApp(
      const AplikasiBelumDikonfigurasi(
        pesan: 'lib/firebase_options.dart masih berisi nilai contoh '
            '(apiKey: GANTI-apiKey, projectId: GANTI-projectId).',
      ),
    );
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(AplikasiBelumDikonfigurasi(pesan: '$e'));
    return;
  }

  // Firestore di web memakai WebChannel: satu sambungan dibiarkan terbuka
  // untuk mengalirkan perubahan. Proxy dan antivirus tertentu menahan
  // sambungan seperti itu, sehingga permintaan tidak pernah selesai dan
  // layar berputar tanpa pesan apa pun. Auto-detect hanya beralih ke
  // long-polling bila WebChannel memang gagal, jadi jaringan normal tidak
  // ikut diperlambat.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      webExperimentalAutoDetectLongPolling: true,
    );
  } catch (e) {
    // Hot restart menjalankan ulang main() tanpa memuat ulang halaman,
    // sedangkan instance Firestore di sisi JavaScript sudah berjalan dan
    // pengaturannya tidak bisa diubah lagi. Muat ulang halaman (F5) supaya
    // pengaturan ini benar-benar terpakai.
    debugPrint('Pengaturan transport Firestore tidak diterapkan: $e');
  }

  runApp(const LaporKampusApp());
}

/// Akar aplikasi: tema dan halaman pertama.
///
/// Kode halaman tidak ditulis di file ini. Setiap halaman punya file
/// sendiri di lib/pages/ supaya mudah ditambah dan diperiksa.
class LaporKampusApp extends StatelessWidget {
  const LaporKampusApp({
    super.key,
    this.halamanAwal,
    this.layanan,
    this.auth,
  });

  /// Halaman pertama aplikasi.
  ///
  /// Bawaannya gerbang status login. Widget test mengisi parameter ini
  /// supaya pengujian tidak perlu menghubungi Firebase (materi Minggu 9
  /// slide 23: "pakai halamanAwal pada test").
  final Widget? halamanAwal;

  /// Sumber data. Bawaannya Firestore; test mengisi [LayananMemori].
  ///
  /// Konstruksi LayananFirestore tidak menyentuh Firebase, karena instance
  /// baru diambil saat metodenya dipanggil. Itu sebabnya parameter ini
  /// boleh kosong pada aplikasi sungguhan.
  final LayananData? layanan;

  /// Sumber autentikasi. Bawaannya Firebase; test mengisi `AuthMemori`.
  ///
  /// Sama seperti [layanan]: `AuthFirebase` tidak menyentuh Firebase saat
  /// dibuat, baru ketika metodenya dipanggil.
  final AuthLayanan? auth;

  @override
  Widget build(BuildContext context) {
    // LingkupData membungkus MaterialApp, bukan mengisi `home`. Kalau
    // diletakkan di dalam home, halaman hasil Navigator.push tidak bisa
    // membacanya karena berada di rute lain.
    //
    // Yang dibagikan di sini hanya sumber data dan autentikasi. UID tidak
    // ikut karena baru diketahui setelah login; nilainya diteruskan lewat
    // konstruktor (HalamanUtama -> Beranda/Laporan Saya -> Form/Detail).
    return LingkupData(
      layanan: layanan ?? const LayananFirestore(),
      auth: auth ?? const AuthFirebase(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'LaporKampus',
        theme: buildTemaLaporKampus(),
        home: halamanAwal ?? const CekStatusLogin(),
      ),
    );
  }
}
