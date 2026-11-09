# Tabel Uji Login — LaporKampus

Diuji pada Chrome dengan project Firebase `laporkampus-af3b5`,
provider Email/Password, Flutter 3.47.7.

**Cara mengisi:** jalankan `flutter run -d chrome`, lalu lakukan tiap kasus
dan tulis apa yang benar-benar terlihat pada kolom **Hasil nyata**. Tulis
apa adanya, termasuk bila hasilnya tidak sesuai harapan — kolom itu yang
menunjukkan pengujiannya sungguh dilakukan, bukan disalin dari dugaan.

## Kasus wajib

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
| - | --------- | --------------------- | ----------- |
| 1 | Login dengan email dan password benar | Halaman Beranda tampil | Sesuai. Langsung masuk ke Beranda tanpa menekan apa pun; Chrome menawarkan menyimpan password |
| 2 | Login dengan password salah | Pesan "Email atau password salah" | Sesuai. Pesan muncul, disertai kode asli `invalid-credential` di bawahnya |
| 3 | Login dengan email berformat salah (mis. `salah@domain`) | Pesan "Format email belum benar" | Sesuai. Pesan muncul di bawah kolom, bingkai kolom menjadi merah |
| 4 | Menekan Masuk dengan kedua kolom kosong | Kedua kolom menampilkan pesan masing-masing | Sesuai. Tiga pesan muncul sekaligus: "NIM atau email wajib diisi", "Password wajib diisi", "Ulangi password wajib diisi" |
| 5 | Daftar memakai email yang sudah terdaftar | Pesan "Email sudah terdaftar. Silakan masuk." | Sesuai. Pesan muncul, disertai kode asli `email-already-in-use` di bawahnya (hanya tampil saat mode debug) |

## Kasus tambahan

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
| - | --------- | --------------------- | ----------- |
| 6 | Mengisi "Ulangi password" berbeda dari Password | Pesan "Password tidak sama" | Sesuai. Pesan muncul dan pendaftaran tidak dijalankan |
| 7 | Menekan F5 (refresh) setelah berhasil masuk | Tetap di Beranda, sesi bertahan | |
| 8 | Menekan ikon keluar di kanan atas Beranda | Kembali ke halaman Masuk | |
| 9 | Masuk lagi memakai akun yang sama | Berhasil tanpa perlu mendaftar ulang | |

Kasus 7–9 membuktikan hal yang khas Minggu 9: sesi dikelola Firebase, bukan
oleh navigasi antar halaman.

## Catatan pengujian

- Semua akun yang dipakai adalah akun simulasi. Jangan memakai password asli.
- Data laporan pada aplikasi masih data simulasi di memori; hanya sesi login
  yang disimpan Firebase. Laporan yang dikirim akan hilang setelah refresh —
  itu perilaku yang diharapkan sampai Firestore dipakai pada Minggu 10.
- Bila sebuah kasus gagal, pesan di layar menyertakan kode asli Firebase
  (mis. `kode: operation-not-allowed`) saat dijalankan dengan `flutter run`.
  Kode itu yang menunjukkan penyebabnya.
- Pada kasus 2, kode yang muncul adalah `invalid-credential`, bukan
  `wrong-password` atau `user-not-found`. Ini sesuai catatan materi Minggu 9
  slide 19: project Firebase baru mengaktifkan perlindungan enumerasi email,
  sehingga kedua kode lama itu tidak lagi dikirim. Ketiganya tetap ditangani
  di `lib/layanan/pesan_galat.dart` untuk project lama.
