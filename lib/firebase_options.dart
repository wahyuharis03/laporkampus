// Konfigurasi Firebase untuk LaporKampus.
//
// Nilai di bawah diambil dari Firebase Console > Project settings > Your apps
// > LaporKampus Web, project laporkampus-af3b5.
//
// Bila nanti project diganti, jangan mengedit dengan tangan kalau masih bisa
// dihindari. Cara yang dianjurkan (materi Minggu 9, slide 12):
//
//   dart pub global activate flutterfire_cli
//   firebase login
//   flutterfire configure --platforms=web
//
// Isi file ini adalah pengenal project, bukan password. Aman di-commit.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'LaporKampus baru dikonfigurasi untuk web. Jalankan '
      'flutterfire configure --platforms=web,android untuk menambah platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCSBn4Kd6tV1QUUFhgRQjFM1Q0yWR74kfg',
    appId: '1:629569031196:web:4dea816e891e677c09e3d9',
    messagingSenderId: '629569031196',
    projectId: 'laporkampus-af3b5',
    authDomain: 'laporkampus-af3b5.firebaseapp.com',
    storageBucket: 'laporkampus-af3b5.firebasestorage.app',
  );

  /// True bila file ini masih berisi nilai contoh dari template.
  ///
  /// Dipakai main() untuk berhenti lebih awal. Tanpa pemeriksaan ini,
  /// formulir login tetap tampil padahal setiap permintaan pasti ditolak
  /// Firebase, sehingga pengguna mengira email atau sandinya yang salah.
  static bool get sudahDikonfigurasi =>
      !web.apiKey.startsWith('GANTI') && !web.projectId.startsWith('GANTI');
}
