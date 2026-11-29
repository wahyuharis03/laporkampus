# Tabel Uji Login — LaporKampus

Diuji pada Chrome dengan project Firebase `laporkampus-af3b5`,
provider Email/Password, Flutter 3.47.7.

Susunan kolom mengikuti modul Minggu 9 bagian 6 (Latihan 4): **#**,
**Kasus uji**, **Input**, **Hasil yang diharapkan**, **Hasil nyata**.

**Cara mengisi:** jalankan `flutter run -d chrome`, lalu lakukan tiap kasus
dan tulis apa yang benar-benar terlihat pada kolom **Hasil nyata**. Tulis
apa adanya, termasuk bila hasilnya tidak sesuai harapan — kolom itu yang
menunjukkan pengujiannya sungguh dilakukan, bukan disalin dari dugaan.

## Kasus wajib

| # | Kasus uji | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ----- | --------------------- | ----------- |
| 1 | Login benar | Akun simulasi terdaftar | Halaman Beranda tampil | Sesuai. Langsung masuk ke Beranda tanpa menekan apa pun; Chrome menawarkan menyimpan password |
| 2 | Password salah | Email benar, password keliru | "Email atau password salah" | Sesuai. Pesan muncul, disertai kode asli `invalid-credential` di bawahnya |
| 3 | Email tidak valid | `salah@domain` | "Format email belum benar" | Sesuai. Pesan muncul di bawah kolom, bingkai kolom menjadi merah |
| 4 | Kolom kosong | — | Kedua kolom menampilkan pesan | Sesuai. Tiga pesan muncul sekaligus: "NIM atau email wajib diisi", "Password wajib diisi", "Ulangi password wajib diisi" |
| 5 | Daftar dengan email terpakai | Email yang sudah terdaftar | "Email sudah terdaftar. Silakan masuk." | Sesuai. Pesan muncul, disertai kode asli `email-already-in-use` di bawahnya |

## Kasus tambahan

| # | Kasus uji | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ----- | --------------------- | ----------- |
| 6 | Ulangi password berbeda | Password `rahasia123`, Ulangi `rahasia` | "Password tidak sama" | Sesuai. Pesan muncul dan pendaftaran tidak dijalankan |
| 7 | Sesi bertahan setelah refresh | Tekan F5 saat di Beranda | Tetap di Beranda | |
| 8 | Keluar | Klik ikon keluar di AppBar Beranda | Kembali ke halaman Masuk | |
| 9 | Masuk ulang | Akun yang sama | Berhasil tanpa daftar ulang | |

Kasus 7–9 membuktikan hal yang khas Minggu 9: sesi dikelola Firebase, bukan
oleh navigasi antar halaman.

## Catatan pengujian

- Semua akun yang dipakai adalah akun simulasi. Jangan memakai password asli.
- Sejak Minggu 10 data laporan disimpan di Cloud Firestore, bukan lagi di
  memori. Karena itu laporan yang dikirim **tetap ada** setelah refresh.
  Bila laporan justru hilang, periksa aturan Firestore lebih dulu — lihat
  `docs/tabel-uji-crud.md` bagian "Persiapan".
- Bila sebuah kasus gagal, pesan di layar menyertakan kode asli Firebase
  (mis. `kode: operation-not-allowed`) saat dijalankan dengan `flutter run`.
  Kode itu yang menunjukkan penyebabnya.
- Pada kasus 2, kode yang muncul adalah `invalid-credential`, bukan
  `wrong-password` atau `user-not-found`. Ini sesuai catatan modul bagian 6:
  project Firebase baru mengaktifkan perlindungan enumerasi email, sehingga
  kedua kode lama itu tidak lagi dikirim. Ketiganya tetap ditangani di
  `lib/layanan/pesan_galat.dart` untuk project lama.
