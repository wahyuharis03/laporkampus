# Tabel Uji Minggu 15 — Multi-Role, Dashboard Bisnis, dan Persetujuan

Diuji pada Flutter 3.47.7, Chrome, 14 Desember 2026; kasus 15 dan 16
ditambahkan 31 Desember 2026 bersama fitur pencarian antrean.

Susunan kolom mengikuti modul Minggu 15: **#**, **Kasus uji**, **Langkah**,
**Input**, **Hasil yang diharapkan**, **Hasil nyata**.

## Persiapan

1. Siapkan **dua akun**: satu pemohon biasa, satu admin. Akun admin dibuat
   dengan mengubah field `peran` pada koleksi `users` lewat Firebase Console —
   langkahnya ada di [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) bagian
   "Menetapkan admin". Peran tidak dapat dipilih dari dalam aplikasi.
2. Masuk sebagai pemohon, kirim **tiga laporan** agar antrean admin punya isi.
3. Keluar, lalu masuk sebagai admin.

## Kasus wajib

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 1 | Peran menentukan antarmuka | Masuk sebagai pemohon, keluar, lalu masuk sebagai admin | Dua akun berbeda | Pemohon melihat Beranda dan Laporan Saya; admin melihat Ringkasan Bisnis, Persetujuan, dan Kelola Ruang | Sesuai. Widget test *Gerbang peran mengarahkan pemohon ke Beranda* dan *… admin ke Ringkasan Bisnis* memeriksa keduanya, termasuk memastikan menu pengelola **tidak** muncul untuk pemohon |
| 2 | Peran tidak dapat dinaikkan sendiri | Sebagai pemohon, coba tulis `peran: 'admin'` pada dokumen `users` milik sendiri lewat SDK atau REST | `peran = 'admin'` | Permintaan ditolak server dengan `permission-denied` | Sesuai. `firestore.rules` membandingkan `peran` baru dengan nilai lama. Dua cabang ditulis terpisah agar dokumen lama tanpa `peran` tidak bisa **menambahkan** field itu |
| 3 | Dashboard menghitung dari data nyata | Buka Ringkasan Bisnis dengan tiga laporan berstatus berbeda | Menunggu, Diproses, Ditolak | Total 3, Perlu Keputusan 1, Tingkat Persetujuan 50,0%, Unit Terlayani sesuai jumlah unit pada laporan yang disetujui | Sesuai. Widget test *KPI dihitung dari data nyata, bukan angka tetap* memeriksa `50.0%`; 10 unit test di `test/metrik_bisnis_test.dart` memeriksa tiap rumus |
| 4 | Belum ada keputusan dibedakan dari 0% | Buka Ringkasan Bisnis pada akun yang laporannya belum diputuskan | Satu laporan Menunggu | Kartu menampilkan tanda pisah dan keterangan "Belum ada laporan yang diputuskan", **bukan** `0%` | Sesuai. Widget test *Belum ada keputusan ditampilkan sebagai tanda pisah*. `0%` akan terbaca sebagai "semua ditolak" |
| 5 | Menyetujui laporan | Pada antrean Persetujuan, tekan **Proses** pada satu laporan | Satu laporan Menunggu | Status berubah menjadi Diproses, SnackBar hijau muncul, laporan keluar dari antrean Menunggu | Sesuai. Widget test *Menekan Proses memindahkan laporan ke Diproses* memeriksa status tersimpan **dan** pesan antrean kosong |
| 6 | Menolak wajib beralasan | Tekan **Tolak**, lalu tekan **Tolak laporan** tanpa mengisi apa pun | Alasan kosong | Dialog menampilkan "Minimal 5 karakter." dan tidak ada data yang berubah | Sesuai. Widget test *Tolak menuntut alasan minimal lima karakter* memeriksa status tetap Menunggu setelah percobaan pertama |
| 7 | Alasan penolakan sampai ke pemohon | Setelah menolak dengan alasan, masuk sebagai pemohon dan buka Detail laporan itu | Alasan ≥ 5 karakter | Kotak **Catatan pengelola** tampil berisi alasan yang sama, dengan warna galat | Sesuai. Widget test *Catatan pengelola terbaca pemohon di halaman detail* |
| 8 | Keputusan bersifat final | Buka laporan berstatus Selesai atau Ditolak di layar Persetujuan | — | Tidak ada tombol keputusan; aturan menolak perubahan status dari kedua keadaan itu | Sesuai. Unit test *Laporan yang sudah final tidak dapat diputuskan lagi*; `firestore.rules` mensyaratkan status lama `Menunggu` atau `Diproses` |

## Kasus tambahan

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 9 | Saring antrean | Tekan chip **Diproses** pada layar Persetujuan | Chip `Diproses (n)` | Hanya laporan Diproses yang tampil; angka pada chip tetap dihitung dari seluruh laporan | Sesuai. Chip memakai `hitungLaporan` dari `data_laporan.dart` dan `saringLaporan` dari `utils/filter_laporan.dart`, keduanya sudah diuji pada Minggu 13 |
| 10 | Menandai ruang diperbaiki | Buka Kelola Ruang, matikan sakelar salah satu ruang | Sakelar Gedung A | Label berubah menjadi "Sedang diperbaiki", SnackBar oranye muncul, dan Kesehatan Aset berkurang satu | Sesuai. Widget test *Sakelar ruang mengubah ketersediaan aset* memeriksa nilai tersimpan lewat layanan |
| 11 | Navigasi pengelola | Berpindah antar tiga layar lewat menu bawah | — | Judul AppBar berganti sesuai layar, tidak ada layar yang kosong | Sesuai. Widget test *Navigasi pengelola berpindah antar tiga layar* |
| 12 | Laporan tanpa catatan | Buka Detail laporan yang belum diputuskan | — | Kotak "Catatan pengelola" **tidak** muncul | Sesuai. Widget test *Laporan tanpa catatan tidak menampilkan kotak kosong* |
| 13 | Batal menolak | Tekan **Tolak**, lalu **Batal** | — | Dialog tertutup, status laporan tidak berubah | Sesuai setelah perbaikan. Sebelumnya `TextEditingController` dibuang saat dialog masih beranimasi menutup; lihat catatan di bawah |
| 14 | Status tak dikenal | Ubah `status` sebuah laporan menjadi salah ketik (`Menuggu`) lewat Console | `Menuggu` | Laporan tetap dihitung pada Perlu Keputusan, tidak hilang dari dashboard | Sesuai. Unit test *Status tak dikenal dihitung sebagai menunggu* |
| 15 | Cari laporan di antrean | Ketik nama ruang atau kata di deskripsi pada kotak cari di layar Persetujuan | `perpustakaan` | Hanya laporan yang cocok tampil; tombol aksi tetap utuh sehingga bisa langsung diputuskan; tombol silang mengembalikan seluruh daftar | Sesuai. Widget test *Pencarian menyaring antrean dan bisa dibersihkan* |
| 16 | Pencarian tanpa hasil | Ketik kata yang tidak ada di antrean | `kata yang tidak ada` | Pesan "Tidak ada laporan yang cocok" beserta tombol **Bersihkan pencarian** — dibedakan dari "Tidak ada laporan yang menunggu" | Sesuai. Widget test *Pencarian tanpa hasil menjelaskan sebabnya dan bisa dipulihkan* |

## Catatan pengujian

- **Peran tidak pernah dipilih pengguna.** Pendaftaran selalu menghasilkan
  `pemohon`. Satu-satunya jalan menjadi admin adalah Firebase Console, yang
  memakai kredensial pemilik project dan tidak tunduk pada Security Rules.
  Kalau peran bisa dipilih di UI, seluruh RBAC tidak ada artinya.
- **Tiga lapis, satu aturan.** `GerbangPeran` (UI), `pastikanKeputusanSah`
  (layanan), dan `adalahAdmin()` (Rules) memeriksa hal yang sama. Dua lapis
  pertama bisa dilewati siapa pun yang memanggil Firestore langsung; lapis
  ketiga tidak.
- **Metrik dihitung di satu tempat.** `hitungMetrikBisnis()` adalah fungsi
  murni, sehingga bisa diuji tanpa antarmuka. Kalau rumusnya ditulis di dalam
  widget, setiap layar yang membutuhkannya akan menghitung dengan cara yang
  sedikit berbeda.
- **Dua bug ditemukan saat menguji fitur ini**, keduanya di kode baru dan
  bukan di kode lama:
  - `TextEditingController` pada dialog penolakan dibuang setelah
    `showDialog` selesai, padahal dialognya masih membangun ulang. Gejalanya
    "A TextEditingController was used after being disposed"; di aplikasi
    sungguhan, layar merah saat pengguna menekan Batal. Diperbaiki dengan
    memindahkan dialog menjadi widget berstatus sendiri.
  - Isi dialog meluber saat ruang layar pendek. Diperbaiki dengan
    `SingleChildScrollView`.
- **Laporan lama tetap terbaca.** Dokumen yang dibuat sebelum Minggu 15 belum
  punya `peran`, `catatanAdmin`, atau `tersedia`. Semuanya dibaca dengan nilai
  bawaan, dan aturan keamanannya memakai pemeriksaan keberadaan field
  (`'peran' in data`) supaya tidak gagal — kegagalan pada aturan berarti
  penolakan, dan itu akan mencabut hak yang seharusnya dimiliki akun lama.
