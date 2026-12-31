// Widget test LaporKampus.
//
// Sejak Minggu 9 aplikasi memakai Firebase Authentication, dan sejak
// Minggu 10 seluruh data berada di Cloud Firestore. Widget test tidak boleh
// menghubungi keduanya, jadi setiap pengujian:
//
// 1. mengisi LaporKampusApp(halamanAwal: ...) untuk melewati gerbang login,
// 2. menyuntikkan LayananMemori lewat parameter layanan.
//
// Ini dua jebakan yang disebut materi Minggu 9 slide 23 dan Minggu 10
// ("widget test gagal → injeksi LayananMemori()").
//
// Aturan bisnis ubah/hapus diuji sebagai fungsi murni karena
// pastikanBolehDiubah() dan pastikanTidakDuplikat() dipakai bersama oleh
// LayananFirestore dan LayananMemori — menguji keduanya berarti menguji
// aturan yang sama dengan yang berjalan di server.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:laporkampus/data/data_laporan.dart';
import 'package:laporkampus/data/data_pengguna.dart';
import 'package:laporkampus/domain/aturan_laporan.dart';
import 'package:laporkampus/layanan/auth_layanan.dart';
import 'package:laporkampus/layanan/auth_memori.dart';
import 'package:laporkampus/layanan/layanan_memori.dart';
import 'package:laporkampus/layanan/pesan_galat.dart';
import 'package:laporkampus/main.dart';
import 'package:laporkampus/pages/cek_status_login.dart';
import 'package:laporkampus/pages/gerbang_peran.dart';
import 'package:laporkampus/pages/halaman_admin.dart';
import 'package:laporkampus/pages/halaman_konfigurasi.dart';
import 'package:laporkampus/pages/halaman_utama.dart';
import 'package:laporkampus/pages/login_page.dart';

/// Memakai ukuran layar ponsel supaya navigasi yang diuji adalah
/// NavigationBar, bukan NavigationRail versi layar lebar.
void pakaiLayarPonsel(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Sumber data tiruan yang dipakai seluruh pengujian.
late LayananMemori layanan;

/// Sumber autentikasi tiruan.
///
/// Dulu tidak ada padanannya sama sekali: `AuthLayanan` lama memanggil
/// `FirebaseAuth.instance` langsung, sehingga alur masuk dan keluar mustahil
/// diuji. Sekarang setiap pengujian mendapat sesi kosong yang bisa diisi
/// sendiri.
late AuthMemori auth;

/// Membuka aplikasi pada halaman tertentu, tanpa menyentuh Firebase.
Future<void> bukaAplikasi(WidgetTester tester, Widget halaman) async {
  pakaiLayarPonsel(tester);
  await tester.pumpWidget(
    LaporKampusApp(
      halamanAwal: halaman,
      layanan: layanan,
      auth: auth,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> masukKeBeranda(WidgetTester tester) async {
  await bukaAplikasi(tester, const HalamanUtama(uid: 'uji-uid'));
}

Future<void> bukaFormLaporan(WidgetTester tester) async {
  await masukKeBeranda(tester);
  await tester.tap(find.text('Buat Laporan'));
  await tester.pumpAndSettle();
}

Future<void> bukaLaporanSaya(WidgetTester tester) async {
  await masukKeBeranda(tester);
  await tester.tap(find.text('Laporan Saya'));
  await tester.pumpAndSettle();
}

/// Membuka kerangka pengelola langsung, tanpa melewati gerbang peran.
///
/// Gerbang peran diuji terpisah; pengujian alur persetujuan tidak perlu
/// mengulang pemeriksaan peran setiap kali.
Future<void> bukaAdmin(WidgetTester tester, {int indeksAwal = 0}) async {
  await bukaAplikasi(
    tester,
    HalamanAdmin(uid: 'uji-uid', nama: 'Pengelola', indeksAwal: indeksAwal),
  );
}

/// Mengisi kolom login lalu menekan tombol utama.
Future<void> isiLogin(
  WidgetTester tester, {
  required String identitas,
  required String password,
  String? ulangi,
}) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Masukkan NIM atau email'),
    identitas,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Minimal 6 karakter'),
    password,
  );
  if (ulangi != null) {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ketik ulang password'),
      ulangi,
    );
  }
  // Mode Daftar punya empat kolom, sehingga pada layar ponsel tombolnya
  // berada di bawah lipatan. Pengguna sungguhan menggulir dulu; pengujian
  // melakukan hal yang sama supaya ketukan tidak jatuh di luar layar.
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(FilledButton));
  await tester.pump();
}

/// Satu laporan contoh. Tanggal dan id bisa diganti per kasus uji.
///
/// Tanggal bawaan sengaja memakai hari ini, bukan tanggal tetap. Form
/// membuka pemilih tanggal pada tanggal hari ini; kalau contoh laporan
/// dipatok ke tanggal lain, uji "laporan ganda" hanya lulus pada tanggal
/// tertentu saja.
Laporan contohLaporan({
  String id = 'l1',
  String pelaporUid = 'uji-uid',
  String status = statusMenunggu,
  String ruangId = 'GEDUNG-A',
  String lokasi = 'Gedung A',
  String kategori = 'Listrik',
  DateTime? tanggal,
  int jumlahUnit = 2,
}) {
  return Laporan(
    id: id,
    pelaporUid: pelaporUid,
    ruangId: ruangId,
    lokasi: lokasi,
    kategori: kategori,
    urgensi: 'Tinggi',
    tanggal: tanggal ?? DateTime.now(),
    jumlahUnit: jumlahUnit,
    deskripsi: 'Empat lampu di ruang kuliah mati sejak dua hari lalu.',
    status: status,
    dibuatPada: DateTime(2026, 11, 20, 9),
  );
}

/// Memilih salah satu isi dropdown berdasarkan indeks dropdown-nya.
Future<void> pilihDropdown(
  WidgetTester tester,
  int indeks,
  String nilai,
) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>).at(indeks));
  await tester.pumpAndSettle();
  await tester.tap(find.text(nilai).last);
  await tester.pumpAndSettle();
}

/// Mengisi seluruh kolom form sampai siap dikirim.
Future<void> isiFormLengkap(
  WidgetTester tester, {
  String jumlah = '3',
  String deskripsi = 'Kabel jaringan putus sehingga praktikum terhenti.',
}) async {
  await pilihDropdown(tester, 0, 'Gedung B');
  await pilihDropdown(tester, 1, 'Jaringan & Internet');
  await pilihDropdown(tester, 2, 'Tinggi');

  // TextFormField ke-0 adalah tanggal, ke-1 jumlah, ke-2 deskripsi.
  await tester.tap(find.byType(TextFormField).at(0));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(1), jumlah);
  await tester.enterText(find.byType(TextFormField).at(2), deskripsi);
}

void main() {
  setUp(() {
    layanan = LayananMemori();
    auth = AuthMemori();
  });

  group('Aturan akun', () {
    test('Nama cadangan profil membuang domain email', () {
      expect(
        namaCadanganProfil(identitas: '23.01.55.0003'),
        '23.01.55.0003',
      );
      expect(
        namaCadanganProfil(identitas: 'wahyuudowo3@gmail.com'),
        'wahyuudowo3',
      );
      expect(
        namaCadanganProfil(
          namaTampilan: 'Wahyu Hari Santosa',
          identitas: 'apa@pun.id',
        ),
        'Wahyu Hari Santosa',
      );
      expect(namaCadanganProfil(email: 'a@b.c'), 'a');
      expect(namaCadanganProfil(), 'Pengguna');
    });

    test('NIM diubah menjadi email Firebase', () {
      expect(
        emailDariIdentitas('23.01.55.0003'),
        '23.01.55.0003@laporkampus.app',
      );
    });

    test('Email yang sudah berbentuk email dipakai apa adanya', () {
      expect(
        emailDariIdentitas('  Wahyu@Contoh.com '),
        'wahyu@contoh.com',
      );
    });

    test('Kode kesalahan kredensial disamakan pesannya', () {
      expect(pesanDariKode('invalid-credential'), 'Email atau password salah');
      expect(pesanDariKode('wrong-password'), 'Email atau password salah');
      expect(pesanDariKode('user-not-found'), 'Email atau password salah');
    });

    test('Kode kesalahan lain punya pesan sendiri', () {
      expect(
        pesanDariKode('email-already-in-use'),
        'Email sudah terdaftar. Silakan masuk.',
      );
      expect(
        pesanDariKode('weak-password'),
        'Password terlalu lemah, minimal 6 karakter',
      );
      expect(
        pesanDariKode('operation-not-allowed'),
        'Login email/password belum diaktifkan',
      );
      expect(
        pesanDariKode('api-key-not-valid'),
        contains('Konfigurasi Firebase belum benar'),
      );
      expect(
        pesanDariKode('configuration-not-found'),
        contains('belum menyiapkan Authentication'),
      );
      expect(
        pesanDariKode('kode-yang-tidak-dikenal'),
        'Terjadi kesalahan. Silakan coba lagi.',
      );
    });

    test('Penolakan server menyebut peran admin, bukan hanya kepemilikan', () {
      // Kalimat lama hanya menyebut "bukan milik Anda". Saat admin menekan
      // Proses dan rules belum di-Publish, pesan itu menuntun pengguna ke
      // arah yang salah. Tiga sebab harus terbaca dalam satu kalimat.
      final String pesan = pesanDariGalat(
        Exception(
          '[cloud_firestore/permission-denied] Missing or insufficient '
          'permissions.',
        ),
      );
      expect(pesan, contains('Security Rules belum di-Publish'));
      expect(pesan, contains('bukan milik Anda'));
      expect(pesan, contains('admin'));
    });
  });

  group('Konfigurasi', () {
    test('firebase.json mendaftarkan firestore.rules', () {
      // BUG-05: tanpa blok ini, perintah deploy di README gagal dengan
      // "No targets in firebase.json match" dan aturan tidak pernah sampai
      // ke server. Kegagalannya diam: hosting tetap ter-deploy, sehingga
      // tidak ada tanda apa pun sampai pengguna ditolak permission-denied.
      final Map<String, dynamic> konfigurasi =
          jsonDecode(File('firebase.json').readAsStringSync())
              as Map<String, dynamic>;
      final Map<String, dynamic>? firestore =
          konfigurasi['firestore'] as Map<String, dynamic>?;
      expect(firestore, isNotNull);
      expect(firestore!['rules'], 'firestore.rules');
      expect(File(firestore['rules'] as String).existsSync(), isTrue);
    });

    testWidgets('Halaman petunjuk tampil bila Firebase gagal disiapkan',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const AplikasiBelumDikonfigurasi(pesan: 'invalid-app-id'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Firebase belum tersambung'), findsOneWidget);
      expect(find.textContaining('invalid-app-id'), findsOneWidget);
      expect(find.textContaining('flutterfire configure'), findsOneWidget);
    });
  });

  group('Halaman login', () {
    testWidgets('Tampil saat pengguna belum masuk', (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      expect(find.text('LaporKampus'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
      expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
    });

    testWidgets('Kolom kosong menampilkan pesan tiap kolom',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.text('NIM atau email wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);
    });

    testWidgets('Email dengan format salah ditolak',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      await isiLogin(
        tester,
        identitas: 'salah@domain',
        password: 'rahasia',
      );

      expect(find.text('Format email belum benar'), findsOneWidget);
    });

    testWidgets('Password kurang dari enam karakter ditolak',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      await isiLogin(
        tester,
        identitas: '23.01.55.0003',
        password: '123',
      );

      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    });

    testWidgets('Mode daftar meminta nama lengkap dan ulangi password',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      expect(find.text('Ketik ulang password'), findsNothing);
      expect(find.text('Nama lengkap'), findsNothing);

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Nama lengkap'), findsOneWidget);
      expect(find.text('Ketik ulang password'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Daftar'), findsOneWidget);
    });

    testWidgets('Ulangi password yang berbeda ditolak',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const LoginPage());

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();

      await isiLogin(
        tester,
        identitas: '23.01.55.0003',
        password: 'rahasia',
        ulangi: 'rahasia2',
      );

      expect(find.text('Password tidak sama'), findsOneWidget);
    });
  });

  group('Sesi dan autentikasi', () {
    test('Keluar mengosongkan sesi di AuthMemori', () async {
      final AuthMemori sesi = AuthMemori(
        penggunaAwal: const PenggunaAuth(uid: 'uji-uid'),
      );
      addTearDown(sesi.tutup);

      expect(sesi.penggunaAktif?.uid, 'uji-uid');

      await sesi.keluar();

      expect(sesi.penggunaAktif, isNull);
    });

    test('Masuk dengan password salah tidak mengubah sesi', () async {
      final AuthMemori sesi = AuthMemori(
        akun: <String, String>{'23.01.55.0003': 'rahasia'},
      );
      addTearDown(sesi.tutup);

      await expectLater(
        () => sesi.masuk(identitas: '23.01.55.0003', password: 'salah'),
        throwsA(isA<GalatAuth>()),
      );
      expect(sesi.penggunaAktif, isNull);
      expect(sesi.percobaanMasuk, 1);
    });

    test('NIM dan email menuju akun yang sama', () async {
      final AuthMemori sesi = AuthMemori(
        akun: <String, String>{'23.01.55.0003': 'rahasia'},
      );
      addTearDown(sesi.tutup);

      await sesi.masuk(identitas: '23.01.55.0003', password: 'rahasia');
      final String? uidLewatNim = sesi.penggunaAktif?.uid;
      await sesi.keluar();

      await sesi.masuk(
        identitas: '23.01.55.0003@laporkampus.app',
        password: 'rahasia',
      );

      // Keduanya harus bertemu di akun yang sama, bukan membuat dua sesi.
      expect(uidLewatNim, '23.01.55.0003@laporkampus.app');
      expect(sesi.penggunaAktif?.uid, uidLewatNim);
    });

    testWidgets('Gerbang menampilkan halaman login saat belum masuk',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const CekStatusLogin());

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(HalamanUtama), findsNothing);
    });

    testWidgets('Gerbang langsung membuka Beranda saat sesi masih ada',
        (WidgetTester tester) async {
      auth = AuthMemori(
        penggunaAwal: const PenggunaAuth(uid: 'uji-uid'),
      );
      addTearDown(auth.tutup);

      await bukaAplikasi(tester, const CekStatusLogin());

      expect(find.byType(HalamanUtama), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Tombol Keluar mengembalikan pengguna ke halaman login',
        (WidgetTester tester) async {
      auth = AuthMemori(
        penggunaAwal: const PenggunaAuth(uid: 'uji-uid'),
      );
      addTearDown(auth.tutup);

      await bukaAplikasi(tester, const CekStatusLogin());
      expect(find.byType(HalamanUtama), findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(auth.penggunaAktif, isNull);
    });

    testWidgets('Masuk dengan identitas terdaftar membuka Beranda',
        (WidgetTester tester) async {
      auth = AuthMemori(
        akun: <String, String>{'23.01.55.0003': 'rahasia'},
      );
      addTearDown(auth.tutup);

      await bukaAplikasi(tester, const CekStatusLogin());
      expect(find.byType(LoginPage), findsOneWidget);

      await isiLogin(
        tester,
        identitas: '23.01.55.0003',
        password: 'rahasia',
      );
      await tester.pumpAndSettle();

      expect(find.byType(HalamanUtama), findsOneWidget);
      expect(auth.penggunaAktif?.uid, '23.01.55.0003@laporkampus.app');
    });

    testWidgets('Password salah menampilkan pesan dan tetap di halaman login',
        (WidgetTester tester) async {
      auth = AuthMemori(
        akun: <String, String>{'23.01.55.0003': 'rahasia'},
      );
      addTearDown(auth.tutup);

      await bukaAplikasi(tester, const CekStatusLogin());

      await isiLogin(
        tester,
        identitas: '23.01.55.0003',
        password: 'salahsekali',
      );
      await tester.pumpAndSettle();

      expect(find.text('Email atau password salah'), findsOneWidget);
      expect(find.byType(HalamanUtama), findsNothing);
    });

    testWidgets('Mendaftar akun baru langsung membuka Beranda',
        (WidgetTester tester) async {
      // Nama awal dikosongkan supaya pendaftaran benar-benar menulis profil.
      // Dengan nama bawaan yang sudah terisi, halaman login menganggap
      // profil sudah ada dan tidak menulis apa pun — perilaku yang benar,
      // tetapi membuat pengujian ini tidak membuktikan apa-apa.
      layanan = LayananMemori(namaPengguna: '');

      await bukaAplikasi(tester, const CekStatusLogin());

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Wahyu Hari Santosa'),
        'Wahyu Hari Santosa',
      );
      await isiLogin(
        tester,
        identitas: '23.01.55.0003',
        password: 'rahasia',
        ulangi: 'rahasia',
      );
      await tester.pumpAndSettle();

      expect(find.byType(HalamanUtama), findsOneWidget);
      // Nama lengkap dari form ikut tersimpan sebagai profil.
      expect(
        await layanan.ambilNamaPengguna('23.01.55.0003@laporkampus.app'),
        'Wahyu Hari Santosa',
      );
    });
  });

  group('Aturan bisnis ubah dan hapus', () {
    test('Bukan pemilik ditolak', () {
      expect(
        () => pastikanBolehDiubah(
          laporan: contohLaporan(pelaporUid: 'orang-lain'),
          uidAktif: 'uji-uid',
          aksi: 'diubah',
        ),
        throwsA(isA<OperasiDitolakException>()),
      );
    });

    test('Status bukan Menunggu ditolak', () {
      expect(
        () => pastikanBolehDiubah(
          laporan: contohLaporan(status: statusSelesai),
          uidAktif: 'uji-uid',
          aksi: 'dihapus',
        ),
        throwsA(isA<OperasiDitolakException>()),
      );
    });

    test('Pemilik dengan status Menunggu diizinkan', () {
      expect(
        () => pastikanBolehDiubah(
          laporan: contohLaporan(),
          uidAktif: 'uji-uid',
          aksi: 'diubah',
        ),
        returnsNormally,
      );
    });

    test('Laporan ganda pada ruang, kategori, dan tanggal sama ditolak', () {
      final Laporan lama = contohLaporan();
      expect(
        () => pastikanTidakDuplikat(
          semua: <Laporan>[lama],
          calon: contohLaporan(id: 'baru'),
        ),
        throwsA(isA<OperasiDitolakException>()),
      );
    });

    test('Dokumen yang sedang diubah tidak dihitung sebagai duplikat', () {
      final Laporan lama = contohLaporan();
      expect(
        () => pastikanTidakDuplikat(
          semua: <Laporan>[lama],
          calon: lama,
          abaikanId: lama.id,
        ),
        returnsNormally,
      );
    });

    test('Laporan berstatus Selesai tidak menghalangi laporan baru', () {
      final Laporan selesai = contohLaporan(status: statusSelesai);
      expect(
        () => pastikanTidakDuplikat(
          semua: <Laporan>[selesai],
          calon: contohLaporan(id: 'baru'),
        ),
        returnsNormally,
      );
    });
  });

  group('Format tanggal dokumen', () {
    test('Tanggal ditulis dan dibaca kembali tanpa bergeser', () {
      final DateTime asli = DateTime(2026, 11, 5);
      expect(tanggalIso(asli), '2026-11-05');
      expect(tanggalDariIso('2026-11-05'), asli);
    });
  });

  group('Lokasi manual', () {
    test('Huruf besar-kecil dan spasi berlebih menghasilkan id yang sama', () {
      expect(
        idLokasiManual('Gedung D - Ruang D303'),
        idLokasiManual('gedung  d   ruang d303'),
      );
    });

    test('Id manual dikenali sebagai lokasi manual', () {
      expect(idLokasiManualTerpakai(idLokasiManual('Gedung D')), isTrue);
      expect(idLokasiManualTerpakai('GEDUNG-A'), isFalse);
    });
  });

  group('Beranda dan form', () {
    testWidgets('Beranda memakai NavigationBar di layar ponsel',
        (WidgetTester tester) async {
      await masukKeBeranda(tester);

      expect(find.widgetWithText(AppBar, 'Beranda'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Buat Laporan'), findsOneWidget);
      expect(find.text('Laporan Terbaru'), findsOneWidget);
    });

    testWidgets('Tombol keluar tersedia di AppBar Beranda',
        (WidgetTester tester) async {
      await masukKeBeranda(tester);

      expect(find.byTooltip('Keluar'), findsOneWidget);
    });

    testWidgets('Layar lebar memakai NavigationRail, bukan NavigationBar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        LaporKampusApp(
          halamanAwal: const HalamanUtama(uid: 'uji-uid'),
          layanan: layanan,
          auth: auth,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('Beranda menyapa pengguna dengan namanya',
        (WidgetTester tester) async {
      layanan = LayananMemori(namaPengguna: 'Wahyu');
      await masukKeBeranda(tester);

      expect(find.text('Halo, Wahyu'), findsOneWidget);
    });

    testWidgets('Beranda hanya menampilkan laporan milik pengguna sendiri',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          contohLaporan(id: 'milik-sendiri'),
          contohLaporan(
            id: 'milik-orang-lain',
            pelaporUid: 'orang-lain',
            lokasi: 'Perpustakaan Lantai 2',
          ),
        ],
      );

      await masukKeBeranda(tester);

      expect(find.text('Gedung A'), findsOneWidget);
      expect(find.text('Perpustakaan Lantai 2'), findsNothing);
    });

    testWidgets('Tombol Buat Laporan membuka Form Laporan',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);

      expect(find.widgetWithText(AppBar, 'Form Laporan'), findsOneWidget);
      expect(find.text('Kirim Laporan'), findsOneWidget);
    });

    testWidgets('Kirim form kosong menampilkan pesan kesalahan tiap kolom',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(find.text('Ruang wajib dipilih'), findsOneWidget);
      expect(find.text('Kategori wajib dipilih'), findsOneWidget);
      expect(find.text('Tingkat urgensi wajib dipilih'), findsOneWidget);
      expect(find.text('Tanggal wajib diisi'), findsOneWidget);
      expect(find.text('Jumlah unit wajib diisi'), findsOneWidget);
      expect(find.text('Deskripsi wajib diisi'), findsOneWidget);
      expect(layanan.semua, isEmpty);
    });

    testWidgets('Jumlah unit nol ditolak dengan pesan yang jelas',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);

      await tester.enterText(find.byType(TextFormField).at(1), '0');
      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(find.text('Jumlah unit tidak boleh nol'), findsOneWidget);
    });

    testWidgets('Form valid menyimpan laporan lewat layanan',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);
      await isiFormLengkap(tester);

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(layanan.semua.length, 1);
      expect(layanan.semua.last.lokasi, 'Gedung B');
      expect(layanan.semua.last.status, statusMenunggu);
      expect(layanan.semua.last.pelaporUid, 'uji-uid');
      expect(layanan.semua.last.dibuatPada, isNotNull);
      expect(find.widgetWithText(AppBar, 'Beranda'), findsOneWidget);
    });

    testWidgets('Lokasi di luar daftar bisa diisi manual',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);

      // Kolom tambahan membuat form lebih panjang dari layar uji bawaan,
      // sehingga tombol kirim tidak ikut dibangun ListView. Layar ditinggikan
      // supaya seluruh form terlihat tanpa perlu menggulir di dalam uji.
      tester.view.physicalSize = const Size(412, 1500);
      await tester.pumpAndSettle();

      await pilihDropdown(tester, 0, 'Lainnya (isi manual)');
      expect(find.text('Nama lokasi *'), findsOneWidget);

      // Setelah kolom manual muncul, urutan TextFormField bergeser:
      // 0 = nama lokasi, 1 = tanggal, 2 = jumlah, 3 = deskripsi.
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Gedung D - Ruang D303',
      );

      await pilihDropdown(tester, 1, 'Listrik');
      await pilihDropdown(tester, 2, 'Rendah');

      await tester.tap(find.byType(TextFormField).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(2), '2');
      await tester.enterText(
        find.byType(TextFormField).at(3),
        'Stop kontak di ruang D303 mengeluarkan percikan saat dipakai.',
      );

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(layanan.semua.length, 1);
      expect(layanan.semua.last.lokasi, 'Gedung D - Ruang D303');
      expect(layanan.semua.last.ruangId, 'manual-gedung-d-ruang-d303');
    });

    testWidgets('Lokasi manual wajib diisi minimal 5 karakter',
        (WidgetTester tester) async {
      await bukaFormLaporan(tester);

      tester.view.physicalSize = const Size(412, 1500);
      await tester.pumpAndSettle();

      await pilihDropdown(tester, 0, 'Lainnya (isi manual)');
      await tester.enterText(find.byType(TextFormField).at(0), 'D3');

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(find.text('Lokasi minimal 5 karakter'), findsOneWidget);
      expect(layanan.semua, isEmpty);
    });

    testWidgets('Laporan ganda ditolak dan form tetap terbuka',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaFormLaporan(tester);

      // Ruang, kategori, dan tanggal yang sama dengan laporan contoh.
      await pilihDropdown(tester, 0, 'Gedung A');
      await pilihDropdown(tester, 1, 'Listrik');
      await pilihDropdown(tester, 2, 'Tinggi');

      await tester.tap(find.byType(TextFormField).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(1), '2');
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Lampu mati lagi di ruang yang sama seperti laporan sebelumnya.',
      );

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(layanan.semua.length, 1);
      expect(find.textContaining('Sudah ada laporan'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Form Laporan'), findsOneWidget);
    });
  });

  group('Ubah laporan', () {
    testWidgets('Menu Ubah mengisi form dengan data lama',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaLaporanSaya(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ubah Laporan'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('Gedung A'), findsOneWidget);
      expect(find.text('Empat lampu di ruang kuliah mati sejak dua hari lalu.'),
          findsOneWidget);
    });

    testWidgets('Perubahan tersimpan dan field audit tetap utuh',
        (WidgetTester tester) async {
      final Laporan awal = contohLaporan();
      layanan = LayananMemori(laporanAwal: <Laporan>[awal]);
      await bukaLaporanSaya(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(1), '7');
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      final Laporan hasil = layanan.semua.single;
      expect(hasil.jumlahUnit, 7);
      expect(hasil.id, awal.id);
      expect(hasil.pelaporUid, awal.pelaporUid);
      expect(hasil.status, awal.status);
      expect(hasil.dibuatPada, awal.dibuatPada);
      expect(hasil.diubahPada, isNotNull);
    });

    testWidgets('Menu nonaktif saat status bukan Menunggu',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[contohLaporan(status: statusDiproses)],
      );
      await bukaLaporanSaya(tester);

      final PopupMenuButton<String> menu =
          tester.widget<PopupMenuButton<String>>(
        find.byType(PopupMenuButton<String>).first,
      );
      expect(menu.enabled, isFalse);
    });

    // Kasus 2 modul Minggu 11. Berbeda dari "laporan ganda" yang menguji
    // penambahan: di sini dokumennya sudah ada, lalu diubah sampai bentrok
    // dengan dokumen lain. abaikanId membuat dokumen itu sendiri tidak
    // dihitung, tetapi dokumen lain tetap harus menolak.
    testWidgets('Ubah menjadi bentrok ditolak dan data lama utuh',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          contohLaporan(id: 'l1'),
          contohLaporan(
            id: 'l2',
            ruangId: 'GEDUNG-B',
            lokasi: 'Gedung B',
            kategori: 'Jaringan & Internet',
          ),
        ],
      );
      await bukaLaporanSaya(tester);

      // Menu aksi milik kartu "Gedung B", bukan kartu pertama.
      final Finder kartuKedua = find.ancestor(
        of: find.text('Gedung B'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(
          of: kartuKedua,
          matching: find.byIcon(Icons.more_vert),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      // Jadikan sama dengan laporan pertama: Gedung A, kategori Listrik.
      await pilihDropdown(tester, 0, 'Gedung A');
      await pilihDropdown(tester, 1, 'Listrik');

      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sudah ada laporan Listrik'), findsOneWidget);

      final Laporan setelah =
          layanan.semua.firstWhere((Laporan l) => l.id == 'l2');
      expect(setelah.ruangId, 'GEDUNG-B');
      expect(setelah.lokasi, 'Gedung B');
      expect(setelah.kategori, 'Jaringan & Internet');
      expect(layanan.semua.length, 2);
    });
  });

  group('Hapus laporan', () {
    testWidgets('Menekan Batal tidak menghapus apa pun',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaLaporanSaya(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus laporan?'), findsOneWidget);
      expect(find.textContaining('akan dihapus permanen'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();

      expect(layanan.semua.length, 1);
      expect(find.text('Hapus laporan?'), findsNothing);
    });

    testWidgets('Menekan Hapus menghilangkan dokumen',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaLaporanSaya(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(layanan.semua, isEmpty);
      expect(find.textContaining('dihapus'), findsWidgets);
    });

    testWidgets('Laporan milik akun lain tidak dapat dihapus',
        (WidgetTester tester) async {
      // Laporan milik orang lain tidak muncul di daftar, jadi aturan ini
      // diuji langsung pada layanan.
      layanan = LayananMemori(
        laporanAwal: <Laporan>[contohLaporan(pelaporUid: 'orang-lain')],
      );

      await expectLater(
        layanan.hapusLaporan('l1'),
        throwsA(isA<OperasiDitolakException>()),
      );
      expect(layanan.semua.length, 1);
    });
  });

  // Aturan pencariannya sendiri diuji tanpa widget di filter_laporan_test.dart.
  // Yang diperiksa di sini hanya sambungannya ke layar: apakah ketikan benar
  // benar menyaring kartu, apakah angka chip tetap dihitung dari daftar
  // lengkap, dan apakah dua ukuran layar memakai tata letak berbeda.
  group('Cari dan saring', () {
    Laporan berjudul(String id, String lokasi, String status) {
      return contohLaporan(id: id, lokasi: lokasi, status: status);
    }

    testWidgets('Kata kunci menyaring kartu, angka chip tetap lengkap',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          berjudul('a', 'Gedung A', statusMenunggu),
          berjudul('b', 'Perpustakaan Lantai 2', statusDiproses),
          berjudul('c', 'Gedung G - Ruang Lab', statusSelesai),
        ],
      );
      await bukaLaporanSaya(tester);

      expect(find.byType(Card), findsNWidgets(3));
      expect(find.text('Semua (3)'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'perpustakaan');
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Perpustakaan Lantai 2'), findsOneWidget);
      expect(find.text('Gedung A'), findsNothing);

      // Inilah yang membedakan chip berangka dari chip biasa: angkanya
      // dihitung dari daftar lengkap, jadi tetap 3 walaupun layar hanya
      // menampilkan satu kartu.
      expect(find.text('Semua (3)'), findsOneWidget);
      expect(find.text('Menunggu (1)'), findsOneWidget);
    });

    testWidgets('Kata kunci tanpa hasil membedakan dua sebab daftar kosong',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[berjudul('a', 'Gedung A', statusMenunggu)],
      );
      await bukaLaporanSaya(tester);

      await tester.enterText(find.byType(TextField), 'kolam renang');
      await tester.pumpAndSettle();

      // Ada data, hanya tidak lolos saringan. Pesannya harus berbeda dari
      // "Belum ada laporan", kalau tidak pengguna mengira datanya hilang.
      expect(find.text('Tidak ada laporan yang cocok'), findsOneWidget);
      expect(find.text('Belum ada laporan'), findsNothing);
    });

    testWidgets('Kata kunci awal menyaring sejak tampil pertama',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          berjudul('a', 'Gedung A', statusMenunggu),
          berjudul('b', 'Perpustakaan Lantai 2', statusMenunggu),
        ],
      );

      await bukaAplikasi(
        tester,
        const HalamanUtama(
          uid: 'uji-uid',
          indeksAwal: 1,
          kataKunciAwal: 'perpustakaan',
        ),
      );

      // Hanya satu kartu yang lolos, dan kolom cari sudah terisi.
      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Perpustakaan Lantai 2'), findsOneWidget);
      expect(find.text('Gedung A'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'perpustakaan',
      );
    });

    testWidgets('Chip status menyaring tanpa mengubah kata kunci',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          berjudul('a', 'Gedung A', statusMenunggu),
          berjudul('b', 'Gedung B', statusSelesai),
        ],
      );
      await bukaLaporanSaya(tester);

      await tester.tap(find.text('Selesai (1)'));
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Gedung B'), findsOneWidget);
      expect(find.text('Gedung A'), findsNothing);
    });

    testWidgets('Satu pohon widget, dua tata letak',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          berjudul('a', 'Gedung A', statusMenunggu),
          berjudul('b', 'Gedung B', statusSelesai),
        ],
      );
      await bukaLaporanSaya(tester);

      // Ponsel 412 px: kartu bertumpuk satu kolom.
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(GridView), findsNothing);

      // Layar lebar: kartu yang sama disusun dua kolom. Tidak ada widget
      // kedua yang dibangun khusus untuk ini, hanya ambang lebarnya yang
      // berbeda (materi Minggu 13 bagian 5).
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();

      expect(find.byType(GridView), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
      expect(find.text('Gedung A'), findsOneWidget);
      expect(find.text('Gedung B'), findsOneWidget);
    });
  });

  // Kondisi uji keempat dari materi Minggu 14: koneksi gagal.
  //
  // Tiga kondisi sebelumnya (input benar, input salah, data kosong) sudah
  // tersebar di grup-grup di atas. Kondisi ini dulu tidak bisa diuji sama
  // sekali karena LayananMemori selalu berhasil; sekarang kegagalan bisa
  // dinyalakan dan dimatikan di tengah pengujian, sehingga bukan hanya
  // keadaan galat yang teruji, tetapi juga **pemulihannya**.
  //
  // Setiap kasus menempuh dua langkah yang sama: munculkan galat, lalu
  // buktikan tombol pemulihan benar-benar mengembalikan data. Menguji
  // munculnya pesan galat saja tidak membuktikan apa pun — layar yang
  // menampilkan pesan tapi tidak bisa pulih tetap jalan buntu.
  group('Kondisi koneksi gagal', () {
    testWidgets('Beranda menampilkan galat dan pulih lewat Coba lagi',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[contohLaporan()],
        gagalMuat: true,
      );
      await masukKeBeranda(tester);

      expect(find.text('Gagal memuat laporan'), findsOneWidget);
      expect(
        find.text('Tidak dapat terhubung ke Firestore. '
            'Periksa koneksi internet.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(OutlinedButton, 'Coba lagi'), findsOneWidget);

      // Koneksi pulih, lalu pengguna menekan tombol pemulihan.
      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat laporan'), findsNothing);
      expect(find.text('Gedung A'), findsOneWidget);
      // Sapaan ikut pulih pada tekanan tombol yang sama. Dulu hanya daftar
      // laporan yang dibuat ulang, sehingga nama pengguna tertinggal di
      // "Selamat Datang!" sampai halaman dibangun dari nol (BUG-03).
      expect(find.text('Halo, Mahasiswa Uji'), findsOneWidget);
    });

    testWidgets('Laporan Saya menampilkan galat dan pulih lewat Coba lagi',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[contohLaporan()],
        gagalMuat: true,
      );
      await bukaLaporanSaya(tester);

      expect(find.text('Gagal memuat laporan'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Coba lagi'), findsOneWidget);

      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat laporan'), findsNothing);
      expect(find.text('Gedung A'), findsOneWidget);
      // Chip status ikut terisi lagi, bukti bahwa snapshot benar-benar
      // berisi data dan bukan sekadar layar galat yang disembunyikan.
      expect(find.text('Menunggu (1)'), findsOneWidget);
    });

    testWidgets('Form menampilkan galat daftar ruang dan bisa diulang',
        (WidgetTester tester) async {
      layanan = LayananMemori(gagalMuat: true);
      await bukaFormLaporan(tester);

      expect(find.text('Daftar ruang gagal dimuat'), findsOneWidget);
      // Selama daftar ruang belum ada, dropdown ruang sengaja tidak digambar:
      // menampilkan pilihan kosong membuat pengguna mengira tidak ada ruang.
      // Yang tersisa hanya dua dropdown lain, yaitu kategori dan urgensi.
      expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));

      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar ruang gagal dimuat'), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(3));
    });

    testWidgets('Kirim laporan saat jaringan putus tidak mengunci tombol',
        (WidgetTester tester) async {
      layanan = LayananMemori(gagalTulis: true);
      await bukaFormLaporan(tester);
      await isiFormLengkap(tester);

      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      // Pengguna tetap di form — bukan dilempar ke Beranda dengan laporan
      // yang sebenarnya tidak tersimpan.
      expect(find.widgetWithText(AppBar, 'Form Laporan'), findsOneWidget);
      expect(
        find.text('Tidak dapat terhubung ke Firestore. '
            'Periksa koneksi internet.'),
        findsOneWidget,
      );
      expect(layanan.semua, isEmpty);

      // Inti TC-08: indikator memuat harus berhenti dan tombol hidup lagi.
      // Tanpa `finally` pada _kirim, tombol tertinggal mati dan pengguna
      // harus menutup aplikasi untuk mencoba lagi.
      final FilledButton tombol = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Kirim Laporan'),
      );
      expect(tombol.onPressed, isNotNull);

      // Koneksi pulih: percobaan kedua berhasil tanpa memuat ulang form.
      layanan.aturSimulasiGagal(gagalTulis: false);
      await tester.tap(find.text('Kirim Laporan'));
      await tester.pumpAndSettle();

      expect(layanan.semua.length, 1);
      expect(find.widgetWithText(AppBar, 'Beranda'), findsOneWidget);
    });

    testWidgets('Layar lebar tidak menampilkan ringkasan nol saat galat',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[contohLaporan()],
        gagalMuat: true,
      );
      await masukKeBeranda(tester);

      // Susunannya memang dua kolom di layar lebar, jadi galat harus diuji
      // di susunan itu juga — bukan hanya di ponsel.
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat laporan'), findsOneWidget);
      // Panel ringkasan tidak boleh muncul: angka nol akan terbaca sebagai
      // "belum ada laporan", bukan "gagal memuat".
      expect(find.text('Ringkasan'), findsNothing);

      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat laporan'), findsNothing);
      expect(find.text('Ringkasan'), findsOneWidget);
    });

    testWidgets('Hapus laporan saat jaringan putus mempertahankan data',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaLaporanSaya(tester);

      layanan.aturSimulasiGagal(gagalTulis: true);
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Tidak dapat terhubung ke Firestore. '
            'Periksa koneksi internet.'),
        findsOneWidget,
      );
      // Yang gagal di server tidak boleh hilang dari layar. Daftar tetap
      // bersumber dari stream, bukan dari penghapusan lokal yang optimistis.
      expect(layanan.semua.length, 1);
      expect(find.text('Gedung A'), findsOneWidget);
    });
  });

  // Peran, persetujuan, dan dashboard bisnis (materi Minggu 15).
  //
  // Yang diuji di sini adalah lapis pertama RBAC (antarmuka) dan lapis
  // kedua (layanan). Lapis ketiga — Security Rules — tidak dapat diuji dari
  // Flutter, karena ia berjalan di server; isinya diperiksa manual di
  // docs/tabel-uji-crud.md.
  group('Multi-role dan persetujuan', () {
    testWidgets('Gerbang peran mengarahkan pemohon ke Beranda',
        (WidgetTester tester) async {
      await bukaAplikasi(tester, const GerbangPeran(uid: 'uji-uid'));

      expect(find.widgetWithText(AppBar, 'Beranda'), findsOneWidget);
      // Menu pengelola tidak boleh muncul sama sekali, bukan hanya
      // disembunyikan: pemohon tidak punya alasan melihatnya.
      expect(find.text('Ringkasan'), findsNothing);
    });

    testWidgets('Gerbang peran mengarahkan admin ke Ringkasan Bisnis',
        (WidgetTester tester) async {
      layanan = LayananMemori(peranAwal: peranAdmin);
      await bukaAplikasi(tester, const GerbangPeran(uid: 'uji-uid'));

      expect(find.widgetWithText(AppBar, 'Ringkasan Bisnis'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Beranda'), findsNothing);
    });

    testWidgets('KPI dihitung dari data nyata, bukan angka tetap',
        (WidgetTester tester) async {
      // Tiga laporan: satu menunggu, satu diproses, satu ditolak. Dua sudah
      // diputuskan, satu di antaranya disetujui → 50,0%.
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[
          contohLaporan(id: 'a'),
          contohLaporan(id: 'b', status: statusDiproses),
          contohLaporan(id: 'c', status: statusDitolak),
        ],
      );
      await bukaAdmin(tester);

      expect(find.text('Total Pengajuan'), findsOneWidget);
      expect(find.text('Perlu Keputusan'), findsOneWidget);
      expect(find.text('Tingkat Persetujuan'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);
      // Satu unit pada laporan Diproses (contohLaporan memakai 2 unit).
      expect(find.text('Unit Terlayani'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
    });

    testWidgets('Belum ada keputusan ditampilkan sebagai tanda pisah',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[contohLaporan()],
      );
      await bukaAdmin(tester);

      // "0%" akan terbaca sebagai "semua ditolak". Yang benar: belum ada
      // keputusan sama sekali.
      expect(find.text('—'), findsOneWidget);
      expect(find.text('0.0%'), findsNothing);
    });

    testWidgets('Menekan Proses memindahkan laporan ke Diproses',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[contohLaporan()],
      );
      await bukaAdmin(tester, indeksAwal: 1);

      await tester.tap(find.text('Proses'));
      await tester.pumpAndSettle();

      expect(layanan.semua.single.status, statusDiproses);
      // Antrean Menunggu sekarang kosong, dan pesannya menjelaskan sebabnya.
      expect(find.text('Tidak ada laporan yang menunggu'), findsOneWidget);
    });

    testWidgets('Tolak menuntut alasan minimal lima karakter',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[contohLaporan()],
      );
      await bukaAdmin(tester, indeksAwal: 1);

      await tester.tap(find.text('Tolak'));
      await tester.pumpAndSettle();

      // Percobaan pertama: alasan kosong.
      await tester.tap(find.text('Tolak laporan'));
      await tester.pumpAndSettle();
      expect(find.text('Minimal 5 karakter.'), findsOneWidget);
      expect(layanan.semua.single.status, statusMenunggu);

      // Percobaan kedua: alasan cukup panjang.
      await tester.enterText(
        find.byType(TextField).last,
        'Kerusakan sudah diperbaiki pekan lalu',
      );
      await tester.tap(find.text('Tolak laporan'));
      await tester.pumpAndSettle();

      expect(layanan.semua.single.status, statusDitolak);
      expect(
        layanan.semua.single.catatanAdmin,
        'Kerusakan sudah diperbaiki pekan lalu',
      );
    });

    testWidgets('Catatan pengelola terbaca pemohon di halaman detail',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        laporanAwal: <Laporan>[
          contohLaporan(status: statusDitolak).salin(
            catatanAdmin: 'Kerusakan sudah diperbaiki pekan lalu',
          ),
        ],
      );
      await bukaLaporanSaya(tester);
      await tester.tap(find.byType(Card).first);
      await tester.pumpAndSettle();

      expect(find.text('Catatan pengelola'), findsOneWidget);
      expect(
        find.text('Kerusakan sudah diperbaiki pekan lalu'),
        findsOneWidget,
      );
    });

    testWidgets('Laporan tanpa catatan tidak menampilkan kotak kosong',
        (WidgetTester tester) async {
      layanan = LayananMemori(laporanAwal: <Laporan>[contohLaporan()]);
      await bukaLaporanSaya(tester);
      await tester.tap(find.byType(Card).first);
      await tester.pumpAndSettle();

      expect(find.text('Catatan pengelola'), findsNothing);
    });

    testWidgets('Sakelar ruang mengubah ketersediaan aset',
        (WidgetTester tester) async {
      layanan = LayananMemori(peranAwal: peranAdmin);
      await bukaAdmin(tester, indeksAwal: 2);

      expect(find.text('Tersedia'), findsWidgets);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      final List<Ruang> sesudah = await layanan.ambilRuang();
      expect(
        sesudah.firstWhere((Ruang r) => r.idRuang == 'GEDUNG-A').tersedia,
        isFalse,
      );
    });

    testWidgets('Pencarian menyaring antrean dan bisa dibersihkan',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[
          contohLaporan(id: 'a', lokasi: 'Gedung A'),
          contohLaporan(
            id: 'b',
            lokasi: 'Perpustakaan 1',
            kategori: 'Furnitur',
            ruangId: 'PERPUS-1',
          ),
        ],
      );
      await bukaAdmin(tester, indeksAwal: 1);

      expect(find.text('Gedung A'), findsOneWidget);
      expect(find.text('Perpustakaan 1'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'perpustakaan');
      await tester.pumpAndSettle();

      // Yang tidak cocok hilang, yang cocok tetap ada — dan tetap bisa
      // diputuskan karena kartunya utuh, bukan sekadar tersaring tampilannya.
      expect(find.text('Gedung A'), findsNothing);
      expect(find.text('Perpustakaan 1'), findsOneWidget);
      expect(find.text('Proses'), findsOneWidget);

      await tester.tap(find.byTooltip('Bersihkan pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Gedung A'), findsOneWidget);
      expect(find.text('Perpustakaan 1'), findsOneWidget);
    });

    testWidgets('Pencarian tanpa hasil menjelaskan sebabnya dan bisa dipulihkan',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[contohLaporan()],
      );
      await bukaAdmin(tester, indeksAwal: 1);

      await tester.enterText(find.byType(TextField).first, 'kata yang tidak ada');
      await tester.pumpAndSettle();

      // Bedakan dari "belum ada yang menunggu": kalau pesannya sama, admin
      // mengira antrean sudah kosong padahal hanya kata kuncinya meleset.
      expect(find.text('Tidak ada laporan yang cocok'), findsOneWidget);
      expect(find.text('Tidak ada laporan yang menunggu'), findsNothing);

      await tester.tap(find.text('Bersihkan pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Gedung A'), findsOneWidget);
    });

    testWidgets('Navigasi pengelola berpindah antar tiga layar',
        (WidgetTester tester) async {
      layanan = LayananMemori(
        peranAwal: peranAdmin,
        laporanAwal: <Laporan>[contohLaporan()],
      );
      await bukaAdmin(tester);

      // Label 'Persetujuan' juga menjadi judul AppBar setelah dibuka, jadi
      // ketukan diarahkan ke yang pertama — yaitu menu navigasi.
      await tester.tap(find.text('Persetujuan').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Persetujuan'), findsOneWidget);

      await tester.tap(find.text('Ruang').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Kelola Ruang'), findsOneWidget);
    });
  });
}
