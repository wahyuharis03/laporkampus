# Tabel Uji Login — LaporKampus

Diuji pada Chrome dengan project Firebase `laporkampus-af3b5`,
provider Email/Password, Flutter 3.47.7.

**Cara mengisi:** jalankan `flutter run -d chrome`, lalu lakukan tiap kasus
dan tulis apa yang benar-benar Anda lihat pada kolom **Hasil nyata**. Tulis
apa adanya, termasuk bila hasilnya tidak sesuai harapan — kolom itu yang
menunjukkan pengujiannya sungguh dilakukan, bukan disalin dari dugaan.

## Kasus wajib

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
| - | --------- | --------------------- | ----------- |
| 1 | Login dengan email dan password benar | Halaman Beranda tampil | |
| 2 | Login dengan password salah | Pesan "Email atau password salah" | |
| 3 | Login dengan email berformat salah (mis. `salah@domain`) | Pesan "Format email belum benar" | |
| 4 | Menekan Masuk dengan kedua kolom kosong | Kedua kolom menampilkan pesan masing-masing | |
| 5 | Daftar memakai email yang sudah terdaftar | Pesan "Email sudah terdaftar. Silakan masuk." | |

## Bukti tambahan

Tiga kasus ini membuktikan hal yang khas Minggu 9 — bahwa sesi dikelola
Firebase, bukan oleh navigasi antar halaman.

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
| - | --------- | --------------------- | ----------- |
| 6 | Menekan F5 (refresh) setelah berhasil masuk | Tetap di Beranda, sesi bertahan | |
| 7 | Menekan ikon keluar di kanan atas Beranda | Kembali ke halaman Masuk | |
| 8 | Masuk lagi memakai akun yang sama | Berhasil tanpa perlu mendaftar ulang | |

## Catatan pengujian

- Semua akun yang dipakai adalah akun simulasi. Jangan memakai password asli.
- Data laporan pada aplikasi masih data simulasi di memori; hanya sesi login
  yang disimpan Firebase. Laporan yang dikirim akan hilang setelah refresh —
  itu perilaku yang diharapkan sampai Firestore dipakai pada Minggu 10.
- Bila sebuah kasus gagal, pesan di layar sekarang menyertakan kode asli
  Firebase (mis. `kode: operation-not-allowed`) saat dijalankan dengan
  `flutter run`. Kode itu yang menunjukkan penyebabnya.
