# Artefak Discover & Design — LaporKampus

Ringkasan artefak perancangan dari tahap UTS, disajikan sebagai Markdown agar
dapat dibaca dan ditelusuri langsung di GitHub. Versi lengkap beserta gambar
ada di [`proposal-uts.html`](proposal-uts.html) dan
[`Proposal-UTS-LaporKampus.pdf`](Proposal-UTS-LaporKampus.pdf).

Bagian terpenting di sini adalah **§8 Tabel ketertelusuran**: setiap kebutuhan
dipetakan ke berkas kode dan kasus uji yang membuktikannya. Tanpa tabel itu,
artefak perancangan hanya dokumen yang tidak bisa diperiksa.

---

## 1. Problem statement

Mahasiswa kesulitan menyampaikan dan memantau pengaduan kerusakan fasilitas
kampus. Keluhan berpindah lewat grup chat angkatan, pesan pribadi, atau lisan,
sehingga tidak terkumpul dan statusnya tidak diketahui.

| # | Gejala | Akibat |
| - | ------ | ------ |
| 1 | Kanal tersebar | Laporan tidak terkumpul, sulit dihitung |
| 2 | Status tak terlihat | Laporan dikirim berulang |
| 3 | Informasi tidak seragam | Prioritas penanganan sulit ditentukan |
| 4 | Riwayat tidak tersimpan | Masalah sama terulang tanpa catatan |

**Catatan kejujuran data.** Empat gejala ini disusun dari pengamatan
sehari-hari, **bukan** wawancara atau observasi lapangan. Validasi ke pengguna
dan tim Sarpras direncanakan setelah UAS. Aplikasi diposisikan sebagai
purwarupa alur, bukan solusi yang sudah terbukti.

## 2. Persona

**Rani Puspita**, 20 tahun, semester 4, Sistem Informasi. *Persona ilustratif —
bukan hasil penelitian lapangan.*

> "Saya cuma mau lapor sekali, lalu tahu kapan diperbaiki. Tidak perlu chat
> dosen atau menunggu di ruang Sarpras."

Konteks: menemukan kursi patah di ruang B105 saat menunggu kuliah. Melapor
sambil berdiri, memakai ponsel, waktu kurang dari satu menit. Tidak ingin
mengisi formulir panjang atau memasang aplikasi baru.

Kebutuhan: melapor dalam satu menit · tahu status tanpa bertanya ulang ·
melihat riwayat · tanpa memasang aplikasi.

**Pengguna lain.** Petugas Sarpras adalah penerima laporan, tetapi belum
menjadi pengguna aplikasi pada tahap ini. Perannya muncul sebagai pihak yang
mengubah status lewat Firebase Console.

## 3. User story

| ID | User story | Prioritas | Kriteria penerimaan |
| -- | ---------- | --------- | ------------------- |
| US-01 | Masuk memakai NIM dan password agar laporan terhubung dengan identitas saya | Must | Kolom kosong ditolak dengan pesan; isian benar membuka Beranda |
| US-02 | Melaporkan kerusakan lewat satu formulir agar tidak menghubungi banyak pihak | Must | Enam kolom wajib; isian salah ditolak di dekat kolom; isian benar menampilkan SnackBar hijau |
| US-03 | Melihat daftar laporan dan statusnya agar tahu mana yang belum ditangani | Must | Laporan baru tampil; status Menunggu/Diproses/Selesai terlihat; keadaan kosong dijelaskan |
| US-04 | Membuka detail laporan agar bisa memeriksa isi dan riwayatnya | Should | Menekan kartu membuka detail berisi seluruh isian; tombol kembali bekerja |
| US-05 | Menyaring laporan menurut status agar daftar tetap mudah dibaca | Should | Filter mengubah daftar; filter tanpa data menampilkan keadaan kosong |

Mengapa tiga pertama Must: tanpa login identitas pelapor tidak jelas; tanpa
formulir tidak ada data yang bisa ditindaklanjuti; tanpa daftar dan status,
gejala ke-2 tidak terselesaikan. US-04 dan US-05 mempercepat pemantauan, tetapi
alur inti tetap berjalan tanpa keduanya.

## 4. Use case inti

| Aktor | Use case | Prakondisi | Alur utama |
| ----- | -------- | ---------- | ---------- |
| Mahasiswa | Masuk | Punya akun | Isi NIM + password → gerbang sesi membuka Beranda |
| Mahasiswa | Buat laporan | Sudah masuk | Beranda → Form → isi 6 kolom → validasi → tersimpan `Menunggu` |
| Mahasiswa | Lihat daftar | Sudah masuk | Menu Laporan Saya → daftar + chip status |
| Mahasiswa | Cari/filter | Ada laporan | Ketik kata kunci atau tekan chip status |
| Mahasiswa | Ubah laporan | Laporan miliknya, status `Menunggu` | Detail → Ubah → simpan → `diubahPada` terisi |
| Mahasiswa | Hapus laporan | Laporan miliknya, status `Menunggu` | Detail → Hapus → konfirmasi → hilang dari daftar |
| Sarpras | Ubah status | — | **Di luar aplikasi**: Firebase Console |

## 5. User flow

```
Login (NIM + password)
  └─▶ Beranda (ringkasan status)
        ├─▶ Form Laporan (6 kolom) ─▶ validasi ─▶ tersimpan "Menunggu" ─▶ Beranda
        ├─▶ Laporan Saya (daftar + cari + filter)
        │     └─▶ Detail Laporan ─▶ Ubah / Hapus (bila masih "Menunggu")
        └─▶ Detail Laporan
```

Bila validasi gagal: tetap di Form, pesan muncul di bawah kolom yang salah,
laporan tidak dikirim. Bila valid: laporan masuk daftar, SnackBar hijau, kembali
ke Beranda.

## 6. Sitemap dan navigasi

| Kode | Halaman | Posisi | Prioritas |
| ---- | ------- | ------ | --------- |
| H1 | Login | Awal, di luar navigasi | Must |
| H2 | Beranda | Navigasi utama | Must |
| H3 | Form Laporan | `push` dari Beranda | Must |
| H4 | Laporan Saya | Navigasi utama | Must |
| H5 | Detail Laporan | `push` dari H2/H4 | Should |

Navigasi utama memakai `NavigationBar` di ponsel dan berubah menjadi
`NavigationRail` pada lebar ≥ 600 px. Menu yang sama di kedua ukuran: Beranda
dan Laporan Saya. Halaman Form dan Detail dibuka dengan `push`, kembali dengan
`pop`.

**Penyimpangan saat implementasi:** perpindahan setelah login tidak memakai
`Navigator`, melainkan gerbang `CekStatusLogin` yang mendengarkan status sesi.
Alasannya di `CATATAN_MODUL.md` bagian 12.

## 7. Wireframe

Dibuat Minggu 4 di Figma, mengikuti style guide mini: primer maroon `#800020`,
latar `#F5F6F8`, jarak kelipatan 8, radius 10–12, tombol utama 52 px.

Tautan: <https://figma.com/make/RiyY93QWEjZXQP93Cx6Sui>

Kesesuaian dengan implementasi:

| Halaman | Tetap | Berubah |
| ------- | ----- | ------- |
| H1 Login | Logo, dua kolom, tombol utama | Panel kiri jadi abstrak (bukan foto) |
| H2 Beranda | Hero, kartu ringkasan, daftar | Dua kolom asimetris di layar lebar |
| H3 Form | Enam kolom berurutan, tombol di bawah | Tambah opsi lokasi manual |
| H4 Laporan Saya | Filter di atas, kartu di bawah | Chip status berangka |
| H5 Detail | Seluruh isian, status | Menu Ubah/Hapus |

Perubahan yang disengaja: tombol "Buat Laporan" diberi ikon, dan status memakai
chip berwarna agar lebih cepat dibaca.

## 8. Tabel ketertelusuran

Setiap kebutuhan → berkas pelaksana → bukti uji.

| Kebutuhan | Berkas | Bukti |
| --------- | ------ | ----- |
| US-01 Login | `pages/login_page.dart`, `layanan/auth_firebase.dart` | 9 kasus di `tabel-uji-login.md`; widget test *Masuk dengan identitas terdaftar membuka Beranda*, *Password salah menampilkan pesan dan tetap di halaman login* |
| US-02 Form | `pages/form_laporan_page.dart` | Widget test *Kirim form kosong menampilkan pesan kesalahan tiap kolom*, *Jumlah unit nol ditolak*, *Lokasi manual wajib diisi minimal 5 karakter* |
| US-03 Daftar + status | `pages/laporan_saya_page.dart`, `widgets/label_status.dart` | Widget test *Beranda hanya menampilkan laporan milik pengguna sendiri*, *Chip status menyaring tanpa mengubah kata kunci* |
| US-04 Detail | `pages/detail_laporan_page.dart` | Widget test *Menu Ubah mengisi form dengan data lama* |
| US-05 Filter | `utils/filter_laporan.dart` | 16 unit test di `test/filter_laporan_test.dart`; 13 kasus di `tabel-uji-minggu-13.md` |
| BR-01/02 Kepemilikan | `domain/aturan_laporan.dart`, `firestore.rules` | Widget test *Laporan milik akun lain tidak dapat dihapus*, *Menu nonaktif saat status bukan Menunggu* |
| BR-03/04 Anti duplikat | `domain/aturan_laporan.dart` | Widget test *Laporan ganda ditolak dan form tetap terbuka*, *Ubah menjadi bentrok ditolak* |
| BR-06 Field audit | `firestore.rules` | Widget test *Perubahan tersimpan dan field audit tetap utuh*; kasus 3 `tabel-uji-crud.md` |
| F-08 Navigasi responsif | `pages/halaman_utama.dart` | Widget test *Layar lebar memakai NavigationRail*, *Satu pohon widget, dua tata letak* |
| F-09 Firestore | `layanan/layanan_firestore.dart` | 11 kasus di `tabel-uji-crud.md` |
| Ketahanan koneksi gagal | `widgets/keadaan_kosong.dart`, `pages/laporan_saya_page.dart`, `pages/beranda_page.dart` | 6 widget test grup *Kondisi koneksi gagal*; 4 bug jalur gagal di `BUG_LOG.md` |
| Peran pemohon/admin | `pages/gerbang_peran.dart`, `data/data_pengguna.dart` | Widget test *Gerbang peran mengarahkan pemohon ke Beranda*, *Gerbang peran mengarahkan admin ke Ringkasan Bisnis* |
| Keputusan pengelola | `domain/aturan_keputusan.dart`, `pages/admin/persetujuan_page.dart` | 6 unit test grup *Aturan keputusan pengelola*; widget test *Menekan Proses memindahkan laporan ke Diproses*, *Tolak menuntut alasan minimal lima karakter* |
| Dashboard KPI | `utils/metrik_bisnis.dart`, `pages/admin/ringkasan_bisnis_page.dart` | 10 unit test grup *Metrik bisnis*; widget test *KPI dihitung dari data nyata* |
| Catatan kembali ke pemohon | `pages/detail_laporan_page.dart` | Widget test *Catatan pengelola terbaca pemohon di halaman detail* |
| Ketersediaan ruang | `pages/admin/kelola_ruang_page.dart`, `firestore.rules` | Widget test *Sakelar ruang mengubah ketersediaan aset* |
| Sesi dan keluar | `layanan/auth_memori.dart`, `pages/cek_status_login.dart` | Widget test *Tombol Keluar mengembalikan pengguna ke halaman login*, *Gerbang langsung membuka Beranda saat sesi masih ada* |

**Cara membaca tabel ini.** Satu baris tanpa bukti berarti kebutuhan itu belum
dibuktikan, hanya diklaim. Saat ini seluruh baris punya bukti berupa test
otomatis atau kasus uji manual yang hasilnya dicatat.

## 9. Kebutuhan yang sengaja tidak dikerjakan

| Kebutuhan | Alasan |
| --------- | ------ |
| Dashboard petugas Sarpras | Peran kedua menuntut aturan akses berbeda; di luar cakupan **UTS** — dikerjakan Minggu 15 sebagai F-11 |
| Notifikasi otomatis | Butuh Cloud Functions; tidak tersedia di paket Spark |
| Unggah foto | Butuh Firebase Storage dan aturan tambahan; ditunda |
| Peta lokasi | Lokasi kampus kecil dan sudah dikenal; peta menambah beban tanpa manfaat |
| Multi-bahasa | Pengguna tunggal berbahasa Indonesia |
