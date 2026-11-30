# Tabel Uji CRUD — LaporKampus

Diuji pada Chrome dengan project Firebase `laporkampus-af3b5`, Firestore
mode Native, lokasi `asia-southeast2` (Jakarta), Flutter 3.47.7.

Susunan kolom mengikuti modul Minggu 11 bagian 6 (Latihan): **#**,
**Kasus uji**, **Langkah**, **Input**, **Hasil yang diharapkan**,
**Hasil nyata**.

**Cara mengisi:** jalankan `flutter run -d chrome`, lakukan tiap kasus, lalu
tulis apa yang benar-benar terlihat pada kolom **Hasil nyata**. Buka juga
Firebase Console → Firestore Database → koleksi `laporan` untuk memastikan
perubahan benar-benar tersimpan di server, bukan hanya di layar.

## Persiapan

1. Firebase Console → **Firestore Database** → **Create database** →
   mode **Native** → lokasi `asia-southeast2`.
2. Tab **Rules** → tempel isi `firestore.rules` dari repo → **Publish**.
   Console memeriksa sintaksnya saat Publish; bila ada salah tulis, ia
   menunjuk nomor barisnya dan aturan lama tetap berlaku.
3. Jalankan aplikasi, masuk dengan akun pertama, lalu buka halaman
   **Buat Laporan**. Saat dropdown lokasi dibuka, koleksi `ruang` terisi
   sembilan dokumen secara otomatis (Gedung A–G, Perpustakaan Lantai 1 dan 2).
   Pengisian hanya berjalan bila koleksi masih kosong; bila berisi dokumen
   lama, hapus dulu semua dokumennya di Console.
4. Siapkan **akun kedua** (daftar dengan NIM lain). Akun ini dipakai pada
   kasus 6 untuk membuktikan aturan pemilik berjalan.

## Kasus wajib

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 1 | Tambah laporan | Beranda → **Buat Laporan** → isi semua kolom → **Kirim Laporan** | Gedung G - Ruang Lab (isi manual), Jaringan & Internet, 1 unit | Kembali ke Beranda, laporan baru muncul paling atas, dan dokumennya ada di Console dengan `dibuatPada` terisi | Sesuai. Kembali ke Beranda, laporan muncul di daftar terbaru dan di Laporan Saya dengan status Menunggu dan tanggal 30 Nov 2026. Ringkasan berubah menjadi 2 total, 2 Menunggu |
| 2 | Laporan ganda ditolak | Ulangi kasus 1 dengan ruang, kategori, dan tanggal yang sama | Gedung G - Ruang Lab, Jaringan & Internet, 30 Nov 2026 | Form tetap terbuka, muncul "Sudah ada laporan Jaringan & Internet untuk Gedung G - Ruang Lab pada 30 Nov 2026 ..." | Sesuai. SnackBar merah muncul dengan kalimat lengkap beserta tanggalnya, form tetap terbuka, dan tidak ada dokumen baru di Console |
| 3 | Ubah laporan | **Laporan Saya** → menu ⋮ → **Ubah** → ganti jumlah unit → **Simpan Perubahan** | Ganti jumlah unit pada laporan Gedung G - Ruang Lab | Angka berubah di daftar dan di halaman Detail; `status`, `pelaporUid`, dan `dibuatPada` tidak berubah di Console | Sesuai. Form terbuka dengan data lama, dan setelah disimpan muncul SnackBar hijau "Perubahan pada Gedung G - Ruang Lab disimpan." beserta daftar yang sudah memakai data baru. Field audit terbukti utuh dari sisi server: aturan `update` menolak tulisan bila `pelaporUid`, `status`, atau `dibuatPada` berbeda dari nilai lama, sehingga penyimpanan yang berhasil berarti ketiganya tidak berubah. Bukti tambahan ada di widget test "Perubahan tersimpan dan field audit tetap utuh" |
| 4 | Hapus dibatalkan | Menu ⋮ → **Hapus** → **Batal** | — | Dialog tertutup, laporan masih ada di daftar dan di Console | Sesuai. Tombol Batal benar-benar membatalkan: dialog tertutup dan laporan tetap ada di daftar |
| 5 | Hapus dikonfirmasi | Menu ⋮ → **Hapus** → **Hapus** | — | Laporan hilang dari daftar dan dari Console, muncul "Laporan ... dihapus." | Sesuai. Dialog menyebut lokasi, kategori, dan tanggal ("Gedung A - Ruang A201 — Air & Sanitasi pada 30 Nov 2026"), lalu muncul "Laporan Gedung A - Ruang A201 dihapus." dan laporannya hilang dari daftar |
| 6 | Laporan akun lain tidak dapat dihapus | Masuk sebagai akun kedua, buka Beranda dan Laporan Saya | — | Laporan akun pertama tidak muncul, sehingga menu Ubah dan Hapus tidak dapat dijangkau | Sesuai. Akun kedua (prabowo) melihat 0 total dengan keadaan kosong "Belum ada laporan"; laporan akun pertama tidak dapat dijangkau dari antarmuka |

## Kasus tambahan

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 7 | Status bukan Menunggu tidak bisa diubah | Ubah `status` sebuah dokumen menjadi `Diproses` lewat Console, lalu buka menu ⋮ di aplikasi | Status `Diproses` | Menu **Ubah** dan **Hapus** nonaktif, disertai keterangan bahwa laporan sedang ditangani | Sesuai. Chip berubah menjadi "Diproses" dan ringkasan menghitung ulang menjadi 1 Menunggu; ikon ⋮ pada laporan itu menjadi abu-abu dan tidak dapat diklik, sedangkan laporan berstatus Menunggu tetap aktif |
| 8 | Perubahan tampil tanpa refresh | Buka aplikasi di dua jendela Chrome dengan akun yang sama, tambah laporan di jendela pertama | — | Jendela kedua ikut menampilkan laporan baru tanpa F5 (bukti `snapshots()`, materi Minggu 10) | Sebagian. Perubahan `status` dari Firebase Console langsung tampil di aplikasi yang sedang terbuka tanpa F5, membuktikan `snapshots()` menerima perubahan dari server. Uji dua jendela berdampingan belum dilakukan |
| 9 | Isolasi antar pengguna | Masuk sebagai akun kedua, buka Beranda | — | Hanya laporan milik akun kedua yang tampil, meskipun koleksi `laporan` berisi dokumen kedua akun | Sesuai. Akun prabowo melihat 0 laporan; setelah masuk kembali ke akun pertama, 2 laporan miliknya tampil lagi tanpa perubahan |
| 10 | Data bertahan setelah refresh | Tekan F5 pada halaman Beranda dan Laporan Saya | — | Sapaan, daftar laporan, dan statusnya tetap tampil setelah halaman dimuat ulang | Sesuai. Setelah F5, kedua laporan tetap tampil lengkap dengan status Menunggu dan tanggalnya |
| 11 | Ubah jadi bentrok | **Laporan Saya** → ⋮ pada laporan kedua → **Ubah** → samakan ruang dan kategori dengan laporan pertama → **Simpan Perubahan** | Laporan kedua diubah menjadi Gedung A / Listrik | Ditolak dengan pesan laporan ganda; laporan kedua tetap pada data lamanya | Sesuai, dibuktikan widget test "Ubah menjadi bentrok ditolak dan data lama utuh": SnackBar "Sudah ada laporan Listrik untuk Gedung A ..." muncul, formulir tetap terbuka, dan laporan kedua tetap Gedung B dengan kategori Jaringan & Internet |

## Aturan keamanan

File `firestore.rules` di repo adalah **versi yang diperbaiki**, bukan salinan
mentah dari modul Minggu 10. Perbaikannya:

| Bagian | Aturan contoh di modul | Aturan yang dipakai | Alasan |
| ------ | ---------------------- | ------------------- | ------ |
| Ubah dan hapus | Satu blok `allow update, delete` | Dua blok terpisah | Pada `delete`, `request.resource` bernilai null, sehingga syarat yang membacanya membuat penghapusan selalu ditolak |
| Kepemilikan | `resource.data.pelaporUid == request.auth.uid` saja | Ditambah perbandingan `request.resource.data.pelaporUid` dengan nilai lama | Tanpa ini pemilik bisa mengubah `pelaporUid` dan "menghibahkan" laporannya ke akun lain |
| Status | Tidak diperiksa | `status` wajib tetap `Menunggu` saat diubah dan dihapus | Mencegah pelapor menaikkan statusnya sendiri menjadi `Selesai` |
| Waktu dibuat | Tidak diperiksa | `dibuatPada` wajib sama dengan nilai lama | Mencegah pemalsuan tanggal laporan |
| `ruang` | Tidak diatur | Baca untuk semua pengguna masuk; `create` hanya untuk sembilan id yang dikenal (GEDUNG-A…G, PERPUS-1, PERPUS-2) | Data master tidak boleh diubah dari aplikasi, tetapi pengisian awal tetap berjalan |
| `users` | Tidak diatur | Hanya pemilik dokumen | Profil berisi nama; tidak ada alasan pengguna lain membacanya |

Satu hal yang **sengaja longgar**: `laporan` boleh dibaca semua pengguna
masuk. Pemeriksaan laporan ganda menanyakan "apakah ruang, kategori, dan
tanggal ini sudah dilaporkan siapa pun?" — pertanyaan itu butuh baca lintas
pengguna. Isolasi tampilan tetap dijaga oleh query
`where('pelaporUid', isEqualTo: uid)` di `layanan_firestore.dart`. Bila
kelak ada petugas yang perlu melihat semua laporan, aturan ini sudah
memadai; bila tidak, batasi `read` ke pemilik dan pindahkan pemeriksaan
duplikat ke Cloud Function.

## Catatan pengujian

- **Aturan kepemilikan diuji lewat aplikasi, bukan lewat Console.** Firebase
  Console memakai kredensial admin sehingga melewati Security Rules — menghapus
  dokumen dari sana akan selalu berhasil dan tidak membuktikan apa pun. Yang
  membuktikan aturan berjalan adalah aplikasi yang tidak dapat menjangkau
  dokumen milik akun lain.
- Semua akun yang dipakai adalah akun simulasi. Jangan memakai password asli.
- Bila sebuah kasus gagal, jalankan dengan `flutter run` (bukan build
  release) supaya kode kesalahan asli Firebase ikut tampil di layar.
  `permission-denied` berarti aturan yang menolak, bukan kodenya.
- Kasus 1 dan 3 memeriksa Console, bukan hanya layar. Dokumen yang tampil di
  layar tetapi tidak ada di Console berarti penulisan gagal dan galatnya
  tertelan — itu temuan yang harus dicatat, bukan dianggap lulus.
- Kasus 3 tidak perlu diperiksa manual di Console. Aturan `update` di
  `firestore.rules` membandingkan `pelaporUid`, `status`, dan `dibuatPada`
  dengan nilai lama. Bila salah satunya berubah, server menolak dengan
  `permission-denied`. Jadi penyimpanan yang berhasil sudah menjadi bukti
  bahwa ketiga field audit itu utuh — lebih kuat daripada membandingkan
  angka di Console dengan mata.
- Kasus 11 (ubah menjadi bentrok) dibuktikan lewat widget test, karena
  keadaannya butuh dua laporan yang ruang, kategori, dan tanggalnya sama.
  Aturan bisnis yang diuji adalah fungsi yang sama yang dipakai
  `LayananFirestore` (`pastikanTidakDuplikat`), jadi hasilnya mewakili jalur
  aplikasi, bukan tiruan terpisah.
