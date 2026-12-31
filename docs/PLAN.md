# Rencana Project — LaporKampus

Spesifikasi, aturan bisnis, arsitektur, dan daftar tugas. Dokumen ini
menjelaskan **apa yang dibangun dan mengapa**, sedangkan README menjelaskan
**cara memakai dan menerbitkannya**.

- Pemilik: Wahyu Hari Santosa · NIM 23.01.55.0003 · Kelas A1
- Mata kuliah: Mobile and Web Application Development, Semester Ganjil 2026/2027
- Repository: <https://github.com/wahyuharis03/laporkampus>
- Aplikasi berjalan: <https://laporkampus-af3b5.web.app>

---

## 1. Masalah yang diselesaikan

Mahasiswa sulit menyampaikan dan memantau pengaduan kerusakan fasilitas
kampus. Keluhan berpindah lewat grup chat angkatan, pesan pribadi, atau lisan,
sehingga tidak terkumpul di satu tempat dan statusnya tidak diketahui.

Empat gejala yang mendasarinya:

| # | Gejala | Akibat |
| - | ------ | ------ |
| 1 | Kanal tersebar | Laporan tidak terkumpul, sulit dihitung |
| 2 | Status tak terlihat | Laporan dikirim berulang lewat saluran berbeda |
| 3 | Informasi tidak seragam | Lokasi dan jenis kerusakan ditulis dengan cara berbeda |
| 4 | Riwayat tidak tersimpan | Masalah yang sama terulang tanpa catatan |

**Catatan kejujuran.** Empat gejala di atas disusun dari pengamatan
sehari-hari, bukan wawancara atau observasi lapangan. Aplikasi ini
diposisikan sebagai purwarupa alur, bukan solusi yang sudah terbukti.

## 2. Ruang lingkup

Termasuk: alur mahasiswa — masuk, melaporkan, melihat daftar, membuka detail,
mengubah, dan menghapus laporan yang masih menunggu.

Tidak termasuk: akun dan dashboard petugas Sarpras, notifikasi otomatis, peta
lokasi, unggah foto sebagai fitur wajib, dan integrasi basis data produksi
pada tahap UTS.

## 3. Kebutuhan fungsional (MoSCoW)

Status per Desember 2026. Kolom terakhir menunjuk berkas pelaksana.

| ID | Kebutuhan | Prioritas | Status | Berkas |
| -- | --------- | --------- | ------ | ------ |
| F-01 | Login memakai NIM dan password, menolak kolom kosong | Must | Selesai | `pages/login_page.dart`, `layanan/auth_firebase.dart` |
| F-02 | Beranda: sapaan, ringkasan status, laporan terbaru | Must | Selesai | `pages/beranda_page.dart` |
| F-03 | Form laporan enam kolom dengan validasi per kolom | Must | Selesai | `pages/form_laporan_page.dart` |
| F-04 | SnackBar merah bila gagal, hijau bila tersimpan | Must | Selesai | `pages/form_laporan_page.dart` |
| F-05 | Daftar laporan dengan status dan keadaan kosong | Must | Selesai | `pages/laporan_saya_page.dart` |
| F-06 | Detail laporan berisi seluruh isian | Should | Selesai | `pages/detail_laporan_page.dart` |
| F-07 | Filter status berangka dan pencarian kata kunci | Should | Selesai | `utils/filter_laporan.dart` |
| F-08 | Navigasi responsif: NavigationBar → NavigationRail | Should | Selesai | `pages/halaman_utama.dart` |
| F-09 | Penyimpanan permanen di Cloud Firestore | Must (UAS) | Selesai | `layanan/layanan_firestore.dart` |
| F-10 | Unggah foto kerusakan | Could | Belum | — |
| F-11 | Dashboard pengelola dan perubahan status (multi-role) | Must (UAS) | Selesai | `pages/halaman_admin.dart`, `utils/metrik_bisnis.dart` |
| F-12 | Notifikasi otomatis saat status berubah | Could | Di luar cakupan | — |

## 4. Aturan bisnis

Ditulis sebagai kode di `lib/domain/aturan_laporan.dart` dan, untuk bagian yang
menyangkut keamanan, diulang di `firestore.rules`. Alasannya: kode memberi
pesan galat yang jelas, sedangkan aturan server menjaga data walau aplikasi
dimanipulasi.

| ID | Aturan | Ditegakkan di |
| -- | ------ | ------------- |
| BR-01 | Laporan hanya dapat diubah atau dihapus oleh pemiliknya | `pastikanBolehDiubah`, `firestore.rules` |
| BR-02 | Perubahan hanya selama status **Menunggu** | idem |
| BR-03 | Laporan ganda ditolak: ruang + kategori + tanggal sama | `pastikanTidakDuplikat` |
| BR-04 | Laporan berstatus **Selesai** tidak dihitung sebagai duplikat | `pastikanTidakDuplikat` |
| BR-05 | Status awal selalu **Menunggu**; hanya Console yang menaikkannya | `layanan_firestore.dart`, `firestore.rules` |
| BR-06 | `pelaporUid`, `status`, dan `dibuatPada` tidak boleh berubah saat update | `firestore.rules` (dibandingkan dengan nilai lama) |
| BR-07 | Jumlah unit 1–50, bilangan bulat | `form_laporan_page.dart`, `firestore.rules` |
| BR-08 | Deskripsi minimal 15 karakter | `form_laporan_page.dart` |
| BR-09 | Nama profil yang sudah tersimpan tidak pernah ditimpa | `pages/login_page.dart` |
| BR-10 | Lokasi di luar daftar memakai id `manual-<slug>` | `idLokasiManual()` |

**BR-03 dan BR-05 terasa bertentangan** — pemeriksaan duplikat membaca laporan
milik semua orang, sedangkan aturan keamanan biasanya hanya mengizinkan pemilik
membaca. Penyelesaiannya dijelaskan di `docs/CATATAN_MODUL.md` bagian 8.

## 5. Arsitektur

Empat lapisan, dengan satu aturan keras: **halaman tidak menyentuh Firebase**.

```
lib/
  main.dart                  akar aplikasi: Firebase, tema, LingkupData
  data/data_laporan.dart     model Laporan/Ruang + pemetaan peta Firestore
  domain/aturan_laporan.dart aturan bisnis murni, tanpa I/O
  layanan/
    layanan_data.dart        kontrak sumber data
    layanan_firestore.dart   pelaksana Firestore
    layanan_memori.dart      tiruan untuk widget test
    auth_layanan.dart        kontrak autentikasi + PenggunaAuth + GalatAuth
    auth_firebase.dart       pelaksana Firebase Auth
    auth_memori.dart         tiruan untuk widget test
    lingkup_data.dart        membagikan layanan + auth ke seluruh halaman
    pesan_galat.dart         kode kesalahan Firebase → kalimat pengguna
  pages/                     satu berkas per halaman (H1–H5 + gerbang login)
  theme/app_theme.dart       palet, jarak, tema Material 3
  utils/filter_laporan.dart  penyaring dan penghitung, fungsi murni
  widgets/                   komponen dipakai ulang
```

Aliran data satu arah:

```
Halaman → LayananData / AuthLayanan → Firestore / Firebase Auth
   ↑                                        │
   └──────── stream (snapshots) ────────────┘
```

Konsekuensi yang bisa diperiksa:

```bash
grep -rn "firebase_auth\|cloud_firestore" lib/pages/   # harus kosong
```

### Mengapa tiga berkas per layanan

Setiap layanan punya kontrak, pelaksana Firebase, dan tiruan memori. Tiruan itu
bukan kemewahan: tanpa `LayananMemori` dan `AuthMemori`, 106 test akan
menghubungi jaringan dan gagal. Pemisahan ini juga yang membuat alur
masuk/keluar bisa diuji — sebelumnya tidak bisa, karena autentikasi berupa
kelas statis.

## 6. Skema data

Tiga koleksi, sesuai rancangan proposal bagian 8.

| Koleksi | Isi | Penulis |
| ------- | --- | ------- |
| `users/{uid}` | `nama`, `diperbaruiPada` | Aplikasi saat daftar/masuk pertama |
| `ruang/{ruangId}` | `namaRuang`, `gedung`, `lantai` | Aplikasi sekali, saat koleksi kosong |
| `laporan/{laporanId}` | `pelaporUid`, `ruangId`, `lokasi`, `kategori`, `urgensi`, `tanggal`, `jumlahUnit`, `deskripsi`, `status`, `dibuatPada`, `diubahPada` | Aplikasi |

`lokasi` sengaja disalin dari `ruang` ke dokumen laporan. Firestore tidak punya
JOIN; menyalin nama ruang membuat daftar cukup sekali baca (denormalisasi).

## 7. Milestone

| Minggu | Luaran | Status |
| ------ | ------ | ------ |
| 1 | Ide aplikasi, kanvas, problem statement | Selesai |
| 2 | Persona, user story, kebutuhan berprioritas, use case | Selesai |
| 3 | User flow, sitemap, prioritas halaman, navigasi | Selesai |
| 4 | Wireframe dan style guide mini (Figma) | Selesai |
| 5 | Project Flutter berjalan, repo, README | Selesai |
| 6 | Lima halaman terhubung, NavigationBar, data simulasi | Selesai |
| 7 | Form dengan validasi, SnackBar, state sederhana | Selesai |
| 8 | UTS: proposal, video, repository | Selesai |
| 9 | Firebase Auth: daftar, masuk, keluar, gerbang login | Selesai |
| 10 | Firestore: `users`/`ruang`/`laporan`, stream, data master | Selesai |
| 11 | CRUD ubah/hapus, kepemilikan, aturan keamanan | Selesai |
| 13 | Pencarian, filter berangka, tata letak responsif, unit test | Selesai |
| 14 | Pengujian empat kondisi, Bug Log P0/P1/P2, pemulihan galat | Selesai |
| 15 | Multi-role RBAC, dashboard KPI, alasan penolakan | Selesai |
| — | Publikasi ke Firebase Hosting | Selesai |
| — | Autentikasi jadi antarmuka yang dapat diuji | Selesai |

Minggu 12 tidak tercatat karena pekan UAS tengah semester.

## 8. Daftar tugas

- [x] Model `Laporan` dan `Ruang` beserta pemetaan peta Firestore
- [x] Tiga layanan dengan kontrak, pelaksana, dan tiruan
- [x] Gerbang status login tanpa `Navigator`
- [x] Form enam kolom dengan validasi per kolom
- [x] CRUD lengkap dengan aturan kepemilikan
- [x] Aturan keamanan Firestore, termasuk tiga field audit
- [x] Pencarian empat kolom dan filter status berangka
- [x] Tata letak responsif 412 / 768 / 1440 px
- [x] 106 test tanpa menghubungi Firebase
- [x] Publikasi `web.app` dengan header cache yang benar
- [x] Empat kondisi uji tercakup, termasuk pemulihan koneksi gagal
- [x] Multi-role pemohon/admin dengan RBAC tiga lapis
- [x] Dashboard KPI bisnis dari fungsi murni yang di-unit-test
- [x] Alasan penolakan wajib, terbaca kembali oleh pemohon
- [ ] Unggah foto kerusakan (F-10)

## 9. Batasan yang diakui

- Satu peran pengguna: mahasiswa. Status hanya berubah lewat Firebase Console.
- Paket Spark: tanpa Cloud Functions, tanpa billing.
- Tanpa unggah foto; bukti kerusakan hanya teks.
- Validasi ke pengguna dan tim Sarpras belum dilakukan.
