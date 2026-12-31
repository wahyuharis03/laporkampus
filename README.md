# LaporKampus — Aplikasi Pelaporan Kerusakan Fasilitas Kampus

Aplikasi pelaporan kerusakan fasilitas kampus lintas platform (**Mobile & Web**)
yang dibangun dari satu basis kode **Flutter** dengan backend **Firebase paket
Spark** (Authentication, Cloud Firestore, dan Firebase Hosting). Mahasiswa
mencatat fasilitas yang rusak dan memantau status penanganannya; pengelola
memutuskan laporan dan melihat ringkasan kinerjanya. Pengaduan tidak lagi
tercecer di grup chat atau disampaikan secara lisan.

- **Demo Web Publik (Firebase Hosting):** <https://laporkampus-af3b5.web.app>
- **Repository GitHub:** <https://github.com/wahyuharis03/laporkampus>
- **Proposal ringkas (PDF):** [`docs/Proposal-UTS-LaporKampus.pdf`](docs/Proposal-UTS-LaporKampus.pdf)
- **Video presentasi UTS:** <https://github.com/wahyuharis03/laporkampus/releases/download/video-uts-final/laporkampus-uts.mp4>
- **Desain Figma (Minggu 4):** <https://www.figma.com/make/RiyY93QWEjZXQP93Cx6Sui/Untitled?code-node-id=0-6&p=f&t=EnpQyA2fcK40nQhe-0&fullscreen=1>
- **Status verifikasi:** Flutter `3.47.7`, `firebase_core` `5.1.0`, `firebase_auth` `7.0.1`, `cloud_firestore` `7.1.0` — `flutter analyze` bersih (**0 issues**), **106 test lulus** (widget + unit), `flutter build web --release` berhasil.

> **Identitas:** Wahyu Hari Santosa · NIM 23.01.55.0003 · Kelas A1 · Proyek
> individu mata kuliah **Mobile and Web Application Development**, Semester
> Ganjil 2026/2027, Program Studi Sistem Informasi, Universitas Stikubank.

---

## 1. Masalah & Solusi

Pengajuan kerusakan fasilitas kampus secara manual (grup chat, lisan, atau
formulir kertas) membuat laporan mudah hilang, status penanganan tidak
transparan, dan pengelola tidak punya data untuk melihat fasilitas mana yang
paling sering rusak. **LaporKampus** menyelesaikan alur itu *end-to-end* untuk
dua kelompok peran:

| Peran (`users.peran`) | Antarmuka | Fitur utama |
| --- | --- | --- |
| **Pemohon** (`pemohon`, bawaan) | `HalamanUtama` (2 tab) | **Beranda** (sapaan, ringkasan status pribadi, laporan terbaru, kartu tips), **Form Laporan** (enam kolom dengan validasi per kolom, dipakai untuk tambah dan ubah), **Laporan Saya** (pencarian, chip status berangka, tata letak 1 kolom ↔ grid 2 kolom), **Detail Laporan** (rincian, ubah/hapus selagi `Menunggu`, kotak **Catatan pengelola**) |
| **Pengelola** (`admin`) | `HalamanAdmin` (3 tab) | **Ringkasan Bisnis** (4 KPI: Total Pengajuan, Perlu Keputusan, Tingkat Persetujuan %, Unit Terlayani, plus utilisasi per ruang dan kesehatan aset), **Persetujuan** (antrean `Menunggu`/`Diproses` dengan pencarian, tombol Proses / Selesaikan / Tolak), **Kelola Ruang** (sakelar ketersediaan aset) |

Alur keputusan yang ditawarkan mengikuti pekerjaan Sarpras yang sebenarnya:

```
Menunggu ──Proses──▶ Diproses ──Selesaikan──▶ Selesai
    │                    │
    └────Tolak───────────┴────▶ Ditolak   (wajib alasan ≥ 5 karakter)
```

`Selesai` dan `Ditolak` bersifat final: tidak ada tombol keputusan lagi, dan
Security Rules menolak perubahan status dari kedua keadaan itu. Keputusan yang
sudah diumumkan ke pemohon tidak boleh berubah diam-diam. Alasan penolakan
tampil kembali di halaman Detail pemohon pada kotak **Catatan pengelola**,
supaya ia tahu apa yang perlu diperbaiki dan tidak mengirim ulang laporan yang
sama.

### Daftar halaman dan navigasi

| Kode | Halaman | Prioritas | Keterangan |
| --- | --- | --- | --- |
| H1 | Login | Must | NIM atau email, dua mode Masuk/Daftar, di luar menu navigasi |
| H2 | Beranda | Must | Sapaan, ringkasan status, tombol aksi utama, laporan terbaru |
| H3 | Form Laporan | Must | Form 6 kolom dengan validasi; dipakai untuk tambah dan ubah |
| H4 | Laporan Saya | Must | Daftar laporan, pencarian, filter status berangka, tata letak responsif |
| H5 | Detail Laporan | Should | Rincian satu laporan, dengan menu Ubah dan Hapus |
| A1 | Ringkasan Bisnis | Must | Khusus admin: empat KPI, utilisasi per ruang, kesehatan aset |
| A2 | Persetujuan | Must | Khusus admin: antrean Menunggu/Diproses dengan pencarian, setujui atau tolak |
| A3 | Kelola Ruang | Should | Khusus admin: menandai ruang sedang diperbaiki |

Navigasi utama memakai `NavigationBar` di ponsel dan berubah menjadi
`NavigationRail` pada lebar layar ≥ 600 px. Menu yang sama dipakai di kedua
ukuran: **Beranda** dan **Laporan Saya** untuk pemohon, **Ringkasan**,
**Persetujuan**, dan **Ruang** untuk admin.

---

## 2. Arsitektur, Skema Data, & Keamanan

### Tech Stack (paket gratis Firebase Spark)

- **Frontend:** Flutter `3.47.7`, Material 3, satu pohon widget untuk ponsel
  dan web. Navigasi `NavigationBar` ↔ `NavigationRail` pada ambang 600 px;
  daftar laporan 1 kolom ↔ grid 2 kolom pada 860 px; Beranda dua kolom
  asimetris pada 940 px ke atas.
- **Autentikasi:** Firebase Authentication (Email/Password). NIM diubah
  menjadi `<nim>@laporkampus.app` karena Firebase mewajibkan email; kolom login
  menerima keduanya.
- **Database:** Cloud Firestore, dibaca lewat `snapshots()` sehingga perubahan
  terlihat tanpa memuat ulang halaman.
- **Hosting:** Firebase Hosting (`firebase.json` → `build/web` dengan *SPA
  rewrite* ke `/index.html` dan header cache per jenis berkas).
- **Huruf:** Plus Jakarta Sans lima bobot di `assets/fonts/` (OFL), bukan
  `google_fonts` — aplikasi tidak perlu jaringan saat dibuka.
- **Paket pub.dev** dibatasi pada `firebase_core`, `firebase_auth`, dan
  `cloud_firestore`.

### Koleksi Cloud Firestore

| Koleksi | Isi | Siapa yang menulis |
| --- | --- | --- |
| `users/{uid}` | Profil: `nama` untuk sapaan Beranda, `peran` (`pemohon`/`admin`), `dibuatPada`/`diperbaruiPada` | Pengguna itu sendiri |
| `ruang/{idRuang}` | Data master lokasi: `namaRuang`, `gedung`, `lantai`, `tersedia` | Aplikasi, sekali saat koleksi masih kosong |
| `laporan/{idLaporan}` | Transaksi: `pelaporUid`, `ruangId`, `lokasi`, `kategori`, `urgensi`, `tanggal`, `jumlahUnit`, `deskripsi`, `status`, `catatanAdmin`, `dibuatPada`, `diubahPada` | Pemilik laporan dan admin (kolom status/catatan) |

Catatan yang perlu diketahui:

- **Pengisian `ruang` hanya berjalan saat koleksi kosong**, supaya data master
  tidak ditimpa setiap aplikasi dibuka. Konsekuensinya: kalau daftar ruang di
  kode diubah, koleksi lama tidak ikut berubah — hapus dulu dokumennya di
  Console, lalu buka halaman **Buat Laporan** agar pengisian ulang berjalan.
- **Sembilan ruang** dengan id sama persis seperti di `lib/data/data_laporan.dart`:
  `GEDUNG-A` … `GEDUNG-G`, lalu `PERPUS-1` dan `PERPUS-2`. Id lain tidak
  terbaca oleh form.
- **Id laporan otomatis** dari Firestore, bukan buatan sendiri, sehingga dua
  laporan yang dikirim bersamaan tidak saling menimpa. `dibuatPada` dan
  `diubahPada` diisi `FieldValue.serverTimestamp()`, jadi jam perangkat yang
  salah tidak merusak urutan.
- **Pengurutan di Dart, bukan `orderBy`.** Menggabungkan `where` pada
  `pelaporUid` dengan `orderBy` pada kolom lain menuntut indeks komposit yang
  butuh beberapa menit dibuat; selama indeks belum ada, query gagal dan layar
  kosong tanpa penjelasan.
- **Dokumen lama tetap terbaca tanpa migrasi**: `peran`, `catatanAdmin`, dan
  `tersedia` dibaca dengan nilai bawaan, dan `firestore.rules` memeriksa
  keberadaan field lebih dulu (`'peran' in data`).

### Keamanan Multi-Role (RBAC 3 Lapis)

Perpindahan antarmuka terjadi otomatis sesuai `users/{uid}.peran`:

| Peran | Bisa apa | Antarmuka |
| --- | --- | --- |
| `pemohon` (bawaan) | Mengirim, mengubah, dan menghapus laporannya sendiri selama masih Menunggu; membaca catatan pengelola | Beranda, Laporan Saya |
| `admin` | Semua di atas, ditambah memutuskan laporan siapa pun dan menandai ruang diperbaiki | Ringkasan Bisnis, Persetujuan, Kelola Ruang |

Keamanannya tiga lapis, dan ketiganya memeriksa hal yang sama:

1. **UI** — `lib/pages/gerbang_peran.dart` memilih `HalamanUtama` atau
   `HalamanAdmin`.
2. **Layanan** — `pastikanKeputusanSah` di `lib/domain/aturan_keputusan.dart`
   menolak keputusan yang tidak sah sebelum data dikirim; `pastikanBolehDiubah`
   dan `pastikanTidakDuplikat` di `lib/domain/aturan_laporan.dart` menjaga
   aturan pemohon.
3. **Security Rules** — `adalahAdmin()` di `firestore.rules` memeriksa peran di
   server. Lapis inilah yang tidak bisa dilewati, karena lapisan pertama dan
   kedua berjalan di perangkat pengguna.

Menyembunyikan menu saja tidak cukup: siapa pun yang memanggil REST API
langsung dapat mencoba menulis. Karena itu `firestore.rules` juga:

- melarang pembuatan `peran: 'admin'` dari aplikasi (`create` wajib
  `peran == 'pemohon'`),
- melarang pengguna mengubah `peran` miliknya sendiri (dibandingkan dengan
  nilai lama; dokumen lama tanpa `peran` diwajibkan tetap tanpa `peran`),
- mengunci tiga field audit (`pelaporUid`, `dibuatPada`, dan isi laporan)
  sehingga pemohon tidak dapat memindahkan laporan ke akun lain atau menaikkan
  statusnya sendiri,
- mewajibkan alasan minimal 5 karakter saat status menjadi `Ditolak`.

### Pemisahan lapisan: halaman tidak menyentuh Firebase

`lib/pages/` tidak boleh mengimpor `firebase_auth` maupun `cloud_firestore`.
Semua akses data lewat `LayananData`, semua autentikasi lewat `AuthLayanan` —
keduanya dibagikan `LingkupData` dan disuntikkan lewat
`LaporKampusApp(layanan:, auth:)`. Setiap layanan punya tiga berkas: kontrak
(`*_layanan.dart`), pelaksana Firebase (`*_firebase.dart`), dan tiruan untuk
test (`*_memori.dart`).

Alasannya bukan kerapian semata. Sebelumnya `AuthLayanan` adalah kelas statis
yang memanggil `FirebaseAuth.instance` langsung, sehingga **alur masuk dan
keluar tidak mungkin diuji** — tidak ada cara menggantinya dengan tiruan.
Sekarang `LingkupData` membagikan `auth` bersama `layanan`, dan pengujian dapat
memulai sesi kosong, memeriksa bahwa tombol Keluar benar-benar mengosongkan
sesi, dan memunculkan kegagalan login tanpa akun sungguhan.

Dua tipe Firebase sengaja tidak dibiarkan bocor ke halaman:

- `User` diganti `PenggunaAuth` (berisi `uid`, `namaTampilan`, `email`), supaya
  `lib/pages/` tidak perlu mengimpor `firebase_auth`.
- `FirebaseAuthException` ditangkap di `auth_firebase.dart` lalu diubah menjadi
  `GalatAuth(kode)`. Kodenya tetap sama, jadi `pesanDariKode` tidak berubah.

Hasilnya bisa diperiksa sendiri:

```bash
grep -rn "firebase_auth\|cloud_firestore" lib/pages/   # harus kosong
```

### Autentikasi

Login memakai Firebase Authentication dengan penyedia Email/Password. Karena
Firebase mewajibkan email sedangkan aplikasi memakai NIM, `auth_layanan.dart`
mengubah NIM menjadi `<nim>@laporkampus.app`. Kolom login tetap menerima
keduanya: bila pengguna mengetik email, dipakai apa adanya.

Sesi dikelola Firebase, jadi tetap bertahan setelah halaman di-refresh.
Perpindahan halaman tidak memakai `Navigator`: `CekStatusLogin` mendengarkan
`statusLogin` dan memilih halaman yang sesuai. Inilah sebabnya setelah login
berhasil halaman berganti sendiri, dan setelah menekan Keluar pengguna kembali
ke halaman masuk.

Pesan kesalahan sengaja tidak membocorkan apakah sebuah email terdaftar. Kode
`invalid-credential`, `wrong-password`, dan `user-not-found` semuanya
ditampilkan sebagai "Email atau password salah".

### Pencarian dan filter

Penyaring ditulis di `lib/utils/filter_laporan.dart` sebagai fungsi murni, lalu
dipakai **bersama** oleh Laporan Saya (pemohon) dan antrean Persetujuan
(admin). Aturannya hanya ada satu dan bisa diuji tanpa membangun antarmuka.

| Hal | Perilaku |
| --- | --- |
| Kolom yang dicari | Lokasi, kategori, deskripsi, dan tanggal |
| Bentuk tanggal | Dicocokkan dalam dua bentuk: `30 Nov 2026` seperti yang tampil di kartu, dan `2026-11-30` seperti yang tersimpan |
| Huruf besar-kecil | Diabaikan; spasi di tepi kata kunci dibuang |
| Angka pada chip | Dihitung dari **daftar lengkap**, bukan hasil saringan, supaya chip tetap bisa dipakai memutuskan status mana yang masih ada isinya |
| Daftar kosong | Dua pesan berbeda: "Belum ada laporan" / "Tidak ada laporan yang menunggu" bila memang belum ada data, "Tidak ada laporan yang cocok" bila ada data tetapi tidak lolos saringan |
| Tata letak Laporan Saya | Satu pohon widget, dua tata letak. Di atas 860 px kartu disusun dua kolom (`GridView`), di bawahnya satu kolom (`ListView`) |
| Tinggi kartu | Dipatok `mainAxisExtent: 164`, bukan `childAspectRatio`, supaya tidak meluber saat judul atau deskripsi memanjang |

Penyaringan dikerjakan di Dart, bukan sebagai query Firestore. Alasannya:
daftar laporan milik satu pengguna masih kecil, sedangkan query akan menambah
biaya baca setiap kali kata kunci berubah, menuntut composite index, dan
Firestore tidak punya pencarian "mengandung" untuk teks bebas.

---

## 3. Cara Menjalankan Lokal

### Prasyarat

- Flutter SDK 3.x, Chrome, Git
- Node.js + Firebase CLI (`npm install -g firebase-tools`) untuk deploy

### Langkah menjalankan

```bash
# 1. Ambil kode
git clone https://github.com/wahyuharis03/laporkampus.git
cd laporkampus

# 2. Pasang dependensi
flutter pub get

# 3. Hubungkan ke project Firebase Anda
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --platforms=web

# 4. Jalankan di Chrome
flutter run -d chrome
```

Sebelum langkah 3, siapkan project Firebase lebih dulu di
`console.firebase.google.com`:

1. Buat project baru, tetap di paket **Spark** (tanpa billing account).
   Gemini dan Google Analytics boleh dimatikan.
2. Buka **Security > Authentication > Sign-in method**, aktifkan
   **Email/Password**. Tanpa langkah ini login gagal dengan
   `operation-not-allowed`.
3. Buka **Firestore Database > Create database**, pilih mode **Native** dan
   lokasi `asia-southeast2` (Jakarta). Mode *Datastore* tidak didukung
   `cloud_firestore`.
4. Masih di Firestore, buka tab **Rules**, tempel isi `firestore.rules` dari
   repo ini, lalu **Publish**. Tanpa langkah ini semua baca/tulis ditolak
   dengan `permission-denied`.
5. Buka **Project settings**, klik ikon `</>` untuk mendaftarkan aplikasi web.

`flutterfire configure` menimpa `lib/firebase_options.dart` dengan nilai dari
project Anda. Bila CLI gagal terpasang, salin objek `firebaseConfig` dari
Project settings lalu ganti setiap nilai bertanda `GANTI` di file itu. Isi file
tersebut adalah pengenal project, bukan password, sehingga aman di-commit.

Bila langkah 3 terlewat, aplikasi tidak menampilkan layar putih: ia berhenti di
halaman petunjuk berisi langkah perbaikan.

Perintah pendukung:

```bash
flutter analyze   # memeriksa masalah kode
flutter test      # menjalankan 106 test tanpa menghubungi Firebase
```

Bila `flutter test` gagal dengan pesan `Invalid WebSocket upgrade request`, itu
ulah proxy di komputer Anda, bukan kode. Jalankan dengan proxy dikosongkan:

```bash
HTTP_PROXY= HTTPS_PROXY= http_proxy= https_proxy= flutter test
```

---

## 4. Panduan Penggunaan & Aktivasi Akun Admin

### A. Alur pemohon (`pemohon`)

1. Buka <https://laporkampus-af3b5.web.app> → pilih **Daftar** → isi nama, NIM
   (mis. `23.01.55.0003`) atau email, dan password minimal 6 karakter.
2. Aplikasi menulis dokumen `users/{uid}` dengan `peran: 'pemohon'` dan
   langsung membuka **Beranda**.
3. Tekan tombol buat laporan → isi **Form Laporan** enam kolom.
4. Kirim. SnackBar hijau muncul bila tersimpan, merah bila masih ada kolom yang
   salah.
5. Pantau di **Laporan Saya**: cari dengan kata kunci, saring lewat chip status
   berangka, buka **Detail** untuk mengubah/menghapus selagi `Menunggu`, dan
   baca **Catatan pengelola** setelah diputuskan.

Aturan validasi form:

| Kolom | Widget | Aturan | Pesan kesalahan |
| --- | --- | --- | --- |
| Lokasi fasilitas | `DropdownButtonFormField` + teks | Wajib dipilih; atau pilih **Lainnya** lalu isi minimal 5 karakter | Lokasi wajib dipilih / Lokasi minimal 5 karakter |
| Kategori kerusakan | `DropdownButtonFormField` | Wajib dipilih | Kategori wajib dipilih |
| Tingkat urgensi | `DropdownButtonFormField` | Wajib dipilih | Tingkat urgensi wajib dipilih |
| Tanggal kejadian | `TextFormField` + `showDatePicker` | Wajib; 30 hari terakhir s.d. hari ini | Tanggal wajib diisi |
| Jumlah unit rusak | `TextFormField` angka | Wajib; angka; > 0; ≤ 50 | Jumlah unit tidak boleh nol / Maksimal 50 unit per laporan |
| Deskripsi kerusakan | `TextFormField` multiline | Wajib; minimal 15 karakter | Deskripsi minimal 15 karakter |

Lokasi memakai dropdown sejak Minggu 10, tetapi tidak tertutup untuk ruang di
luar daftar. Teks bebas membuat "Gedung A", "gedung a", dan "Gedung A Lt.2"
tercatat sebagai tiga lokasi berbeda, sehingga pemeriksaan laporan ganda tidak
pernah cocok. Lokasi manual tetap mendapat id yang stabil: `Gedung D - Ruang
D303` disimpan sebagai `manual-gedung-d-ruang-d303`, jadi dua orang yang
mengetik tempat sama — beda huruf besar-kecil atau spasi — tetap terdeteksi
sebagai duplikat.

### B. Mengaktifkan akun pengelola (`admin`)

Demi mencegah *privilege escalation*, pendaftaran lewat aplikasi selalu
berperan `pemohon`. Untuk menjadikan satu akun sebagai pengelola:

1. Daftar akun baru seperti biasa melalui halaman **Daftar**.
2. Buka **Firebase Console → Cloud Firestore → koleksi `users` → dokumen
   `{uid}`**.
3. Ubah field `peran` dari `pemohon` menjadi `admin` (huruf kecil tanpa spasi),
   lalu **Update**.
4. Muat ulang aplikasi. `GerbangPeran` membaca ulang dokumen itu dan langsung
   berpindah ke antarmuka pengelola tanpa perlu keluar-masuk.

Akun lama yang dokumennya dibuat sebelum fitur peran ada belum punya field
`peran`; tambahkan field itu lewat langkah 2–3 bila ingin menjadikannya admin.
Tanpa field tersebut akun dibaca sebagai pemohon lewat nilai bawaan.

### C. Alur pengelola (`admin`)

1. Masuk dengan akun ber-`peran: "admin"` → otomatis diarahkan ke **Ringkasan
   Bisnis** (4 KPI, utilisasi per ruang, kesehatan aset).
2. Buka tab **Persetujuan** → cari bila perlu → tinjau antrean `Menunggu` →
   tekan **Proses** (status menjadi Diproses) atau **Tolak** (wajib alasan
   minimal 5 karakter). Laporan `Diproses` punya tombol **Selesaikan** dan
   **Tolak**.
3. Buka tab **Kelola Ruang** → geser sakelar untuk menandai ruang sedang
   diperbaiki. Pelapor melihat status itu di halaman Beranda.
4. Keluar, lalu masuk kembali sebagai pemohon untuk melihat hasilnya di
   **Detail** laporan (status dan kotak **Catatan pengelola**).

---

## 5. Build & Deploy ke Firebase Hosting

Aplikasi sudah berjalan di **<https://laporkampus-af3b5.web.app>** lewat
Firebase Hosting. Alamat `*.web.app` dipilih karena tiga hal: tidak perlu
membeli domain, otomatis masuk daftar domain yang diizinkan Firebase
Authentication (jadi login langsung jalan tanpa menambah
`unauthorized-domain`), dan sertifikat HTTPS-nya diurus Firebase. Paket
**Spark sudah cukup** — Firebase Hosting tidak menuntut upgrade ke Blaze.

Urutan lengkap perintah CLI:

```bash
# 1. Pastikan kualitas kode & seluruh test lulus
flutter analyze
flutter test

# 2. Pasang Firebase CLI (sekali saja) & login (--reauth bila token kedaluwarsa)
npm install -g firebase-tools
firebase login --reauth
firebase projects:list

# 3. Bangun versi produksi web & publikasikan Hosting + Security Rules
flutter build web --release
firebase deploy --only hosting,firestore:rules
```

Menerbitkan ulang setelah aplikasi diubah cukup dua baris pertama setelah
`flutter analyze`/`flutter test`:

```bash
flutter build web --release
firebase deploy --only hosting
```

Sekitar satu menit untuk 41 MB. Situs lama tetap hidup sampai unggahan baru
selesai, jadi pengguna tidak pernah melihat halaman setengah jadi.

`firebase login` hanya perlu sekali per komputer; kredensialnya disimpan di
`~/.config/configstore/firebase-tools.json`. Untuk mencabutnya, jalankan
`firebase logout`.

### Isi `firebase.json`

| Bagian | Gunanya |
| --- | --- |
| `firestore.rules` | Menunjuk berkas aturan keamanan yang ikut di-deploy |
| `public: build/web` | Folder hasil `flutter build web` yang diunggah |
| `ignore` | `*.symbols` (6 MB simbol debug) dan `bingkai.html` tidak ikut terkirim |
| `rewrites` | Semua jalur dilayani `index.html`, supaya mengetik URL langsung tidak menghasilkan 404 |
| `headers` | `index.html` dan `flutter_service_worker.js` disajikan `no-cache`, sehingga versi baru langsung terpakai; gambar dan huruf di-cache 7 hari |

Header `no-cache` sengaja dipasang pada **dua** sumber, `/` dan `/index.html`.
Firebase mencocokkan header pada jalur yang diminta, bukan pada hasil rewrite,
jadi tanpa entri `/` halaman utama akan tetap memakai cache bawaan satu jam.

### Batas paket Spark

10 GB penyimpanan dan **360 MB transfer per hari**. Sekali buka pertama
mengunduh sekitar 1,2 MB setelah kompresi brotli (`main.dart.js` 3 MB menjadi
679 KB), sisanya diambil dari cache service worker pada kunjungan berikutnya.
Praktisnya puluhan kunjungan per hari — cukup untuk demo kelas, tetapi bila satu
kelas membuka bersamaan dalam satu menit, batas harian bisa tersentuh.

### Memakai domain sendiri

Firebase Console → **Hosting** → **Add custom domain**, lalu ikuti petunjuk DNS
yang diberikan. Setelah domain baru aktif, tambahkan juga ke
**Authentication → Settings → Authorized domains**, kalau tidak login akan
ditolak dengan `unauthorized-domain`.

---

## 6. Struktur Project

```
laporkampus/
├── firebase.json                 # Hosting (build/web + SPA rewrite) & Rules
├── firestore.rules               # Aturan keamanan Firestore berbasis RBAC
├── .firebaserc                   # Project Firebase yang dipakai saat deploy
├── lib/
│   ├── main.dart                 # init Firebase, tema, halaman pertama
│   ├── firebase_options.dart     # konfigurasi project Firebase
│   ├── data/
│   │   ├── data_laporan.dart     # model Laporan dan Ruang, pemetaan Firestore
│   │   └── data_pengguna.dart    # model Pengguna beserta perannya
│   ├── layanan/
│   │   ├── auth_layanan.dart     # kontrak autentikasi + aturan NIM jadi email
│   │   ├── auth_firebase.dart    # pelaksana Firebase Auth (dipakai aplikasi)
│   │   ├── auth_memori.dart      # tiruan autentikasi untuk widget test
│   │   ├── layanan_data.dart     # kontrak sumber data
│   │   ├── layanan_firestore.dart # pelaksana Firestore (dipakai aplikasi)
│   │   ├── layanan_memori.dart   # tiruan untuk widget test, tanpa jaringan
│   │   ├── lingkup_data.dart     # membagikan layanan + auth ke halaman
│   │   └── pesan_galat.dart      # kode kesalahan Firebase jadi kalimat pengguna
│   ├── domain/
│   │   ├── aturan_laporan.dart   # aturan pemohon: kepemilikan, laporan ganda
│   │   └── aturan_keputusan.dart # aturan admin: transisi status, alasan tolak
│   ├── pages/
│   │   ├── cek_status_login.dart # gerbang status login (StreamBuilder)
│   │   ├── gerbang_peran.dart    # router multi-role: pemohon vs admin
│   │   ├── login_page.dart       # H1 Login, dua mode Masuk dan Daftar
│   │   ├── halaman_konfigurasi.dart # petunjuk bila Firebase belum disiapkan
│   │   ├── halaman_utama.dart    # kerangka pemohon (NavigationBar/Rail)
│   │   ├── beranda_page.dart     # H2 Beranda
│   │   ├── form_laporan_page.dart # H3 Form Laporan (tambah & ubah)
│   │   ├── laporan_saya_page.dart # H4 Laporan Saya
│   │   ├── detail_laporan_page.dart # H5 Detail Laporan
│   │   ├── halaman_admin.dart    # kerangka admin: Ringkasan, Persetujuan, Ruang
│   │   └── admin/
│   │       ├── bilah_admin.dart  # AppBar bersama tiga layar pengelola
│   │       ├── ringkasan_bisnis_page.dart # A1 KPI bisnis & utilisasi ruang
│   │       ├── persetujuan_page.dart # A2 antrean keputusan + pencarian
│   │       └── kelola_ruang_page.dart # A3 sakelar ketersediaan ruang
│   ├── theme/
│   │   └── app_theme.dart        # palet, jarak, dan tema Material 3
│   ├── utils/
│   │   ├── filter_laporan.dart   # penyaring & penghitung laporan, fungsi murni
│   │   └── metrik_bisnis.dart    # KPI bisnis, fungsi murni
│   └── widgets/
│       ├── keadaan_kosong.dart   # keadaan kosong & galat dengan aksi pulih
│       ├── label_status.dart     # chip status Menunggu/Diproses/Selesai/Ditolak
│       └── gerak.dart            # animasi masuk, angka berjalan, kartu angkat
├── test/
│   ├── widget_test.dart          # 74 test: 55 widget + 19 unit
│   ├── filter_laporan_test.dart  # 16 unit test penyaring
│   └── metrik_bisnis_test.dart   # 16 unit test KPI & aturan keputusan
├── docs/
│   ├── PLAN.md                   # spesifikasi, aturan bisnis, arsitektur, milestone
│   ├── ARTEFAK_UTS.md            # artefak Discover & Design + tabel ketertelusuran
│   ├── UI_SPEC.md                # token warna, tipografi, komponen, ambang tata letak
│   ├── FIREBASE_SETUP.md         # memasang Firebase dari nol, termasuk menetapkan admin
│   ├── CATATAN_MODUL.md          # penyimpangan dari modul, beserta alasannya
│   ├── PROGRESS.md               # catatan kemajuan per tugas
│   ├── BUG_LOG.md                # 6 bug, prioritas P0/P1/P2
│   ├── proposal-uts.html         # proposal UTS (sumber)
│   ├── Proposal-UTS-LaporKampus.pdf # proposal UTS (cetak)
│   ├── tabel-uji-login.md        # 9 kasus uji login
│   ├── tabel-uji-crud.md         # 11 kasus uji Firestore dan CRUD
│   ├── tabel-uji-minggu-13.md    # 13 kasus uji pencarian, filter, responsif
│   ├── tabel-uji-minggu-15.md    # 16 kasus uji multi-role, KPI, persetujuan
│   └── screenshot-*.png          # tangkapan layar untuk README
├── assets/
│   ├── gambar/kampus.jpg         # foto gerbang kampus (tidak lagi dipakai)
│   ├── fonts/PlusJakartaSans-*.ttf # lima bobot huruf antarmuka
│   └── fonts/OFL.txt             # lisensi huruf (SIL Open Font License)
├── video-uts/                    # naskah, skrip TTS, komponen video presentasi
└── web/                          # index.html, manifest.json, ikon
```

---

## 7. Pengujian, Dokumentasi & Pemecahan Masalah

### Pengujian otomatis

**106 test lulus** tanpa menghubungi Firebase: 55 widget test + 19 unit test di
`test/widget_test.dart`, 16 unit test penyaring di `test/filter_laporan_test.dart`,
dan 16 unit test KPI di `test/metrik_bisnis_test.dart`. Empat kondisi uji
(input benar, input salah, data kosong, koneksi gagal) tercakup.

### Tabel uji manual

| Berkas | Isi |
| --- | --- |
| [`docs/tabel-uji-login.md`](docs/tabel-uji-login.md) | 9 kasus login: lima wajib dari materi Minggu 9 ditambah sesi bertahan, keluar, dan masuk ulang |
| [`docs/tabel-uji-crud.md`](docs/tabel-uji-crud.md) | 11 kasus Firestore dan CRUD: tambah, laporan ganda, ubah, hapus, kepemilikan, aturan keamanan |
| [`docs/tabel-uji-minggu-13.md`](docs/tabel-uji-minggu-13.md) | 13 kasus pencarian, filter, dan tata letak responsif |
| [`docs/tabel-uji-minggu-15.md`](docs/tabel-uji-minggu-15.md) | 16 kasus multi-role, dashboard KPI, persetujuan, dan pencarian antrean |
| [`docs/BUG_LOG.md`](docs/BUG_LOG.md) | 6 bug: empat di jalur gagal dan dua temuan saat uji multi-role, lengkap dengan langkah reproduksi dan test pengunci |

Kolom "Hasil nyata" diisi setelah aplikasi dijalankan, apa adanya — termasuk
bila hasilnya tidak sesuai harapan.

### Dokumentasi lengkap

| Berkas | Isi |
| --- | --- |
| [`docs/PLAN.md`](docs/PLAN.md) | Spesifikasi, aturan bisnis, arsitektur, skema data, milestone, daftar tugas |
| [`docs/ARTEFAK_UTS.md`](docs/ARTEFAK_UTS.md) | Problem statement, persona, user story, use case, user flow, sitemap, **tabel ketertelusuran** kebutuhan → kode → uji |
| [`docs/UI_SPEC.md`](docs/UI_SPEC.md) | Token warna, tipografi, jarak, komponen, ambang tata letak responsif, aturan gerak |
| [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) | Memasang Firebase dari nol: Auth, Firestore, aturan, Hosting, kuota Spark |
| [`docs/CATATAN_MODUL.md`](docs/CATATAN_MODUL.md) | 13 tempat yang sengaja berbeda dari modul praktikum, beserta alasan dan risikonya |
| [`docs/PROGRESS.md`](docs/PROGRESS.md) | Catatan kemajuan per tugas, ditulis menurun dan hanya ditambah |

Titik masuk yang paling berguna bila Anda baru membuka project ini: `PLAN.md`
untuk memahami keputusan, lalu `ARTEFAK_UTS.md` §8 untuk melihat kebutuhan mana
dibuktikan oleh test yang mana.

### Bila login atau daftar gagal

Saat dijalankan dengan `flutter run`, kode kesalahan asli dari Firebase
ditampilkan kecil di bawah pesan. Itu petunjuk paling cepat.

| Yang terlihat | Artinya | Tindakan |
| --- | --- | --- |
| Halaman "Firebase belum tersambung" | `firebase_options.dart` masih berisi nilai `GANTI` | Jalankan `flutterfire configure --platforms=web` |
| "Konfigurasi Firebase belum benar" (`api-key-not-valid`) | apiKey salah atau belum diganti | Salin ulang `firebaseConfig`, atau jalankan ulang `flutterfire configure` |
| "Login email/password belum diaktifkan" (`operation-not-allowed`) | Penyedia belum aktif | Authentication > Sign-in method > aktifkan Email/Password |
| "Project Firebase belum menyiapkan Authentication" (`configuration-not-found`) | Authentication belum pernah dibuka | Buka menu Authentication sekali, lalu ulangi |
| "Domain ini belum diizinkan" (`unauthorized-domain`) | Domain pemakaian tidak terdaftar | Authentication > Settings > Authorized domains |
| "Email sudah terdaftar. Silakan masuk." (`email-already-in-use`) | Akun sudah ada | Tekan "Sudah punya akun? Masuk" |
| "Email atau password salah" | Kredensial tidak cocok | Periksa kembali; pesan ini sengaja tidak membedakan email salah dan password salah |

Mendaftar dua kali dengan email yang sama selalu gagal, karena Firebase menolak
email duplikat. Untuk mencoba alur pendaftaran lagi, pakai alamat lain atau
hapus akunnya di Firebase Console > Authentication > Users.

### Bila data tidak muncul

| Yang terlihat | Artinya | Tindakan |
| --- | --- | --- |
| "Memuat daftar ruang..." berputar tanpa henti | Firestore belum pernah dibuat, sehingga server menjawab `SERVICE_DISABLED` dan SDK mencoba ulang diam-diam | Firestore Database > **Create database** > Native > `asia-southeast2` |
| `permission-denied` saat membaca | Aturan Firestore belum dipasang atau menolak operasi | Firestore > Rules, tempel `firestore.rules`, **Publish** |
| `permission-denied` saat admin memutuskan laporan | Aturan lama masih terpasang, atau `peran` akun bukan `admin` | `firebase deploy --only firestore:rules`; periksa `users/{uid}.peran` |
| `permission-denied` saat pemohon mengirim laporan | Aturan lama belum mengenal `catatanAdmin` | Sama: terbitkan `firestore.rules` terbaru |
| `No targets in firebase.json match` saat deploy | `firebase.json` tanpa blok `firestore` | Tambahkan `"firestore": {"rules": "firestore.rules"}` |
| Daftar kosong padahal Console berisi dokumen | Dokumen milik akun lain | Isolasi bekerja sebagaimana mestinya; masuk dengan akun pemiliknya |
| "Gagal memuat data" berulang | Firestore belum dibuat, atau masih mode Datastore | Firestore Database > Create database > **Native** |
| Dropdown lokasi kosong | Koleksi `ruang` gagal diisi | Periksa aturan `ruang`; pengisian awal butuh izin `create` |
| Daftar ruang masih menampilkan data lama | Koleksi `ruang` sudah berisi, sehingga pengisian otomatis dilewati | Hapus semua dokumen lama di Console hingga koleksi kosong, lalu buka **Buat Laporan** |
| Sapaan masih "Selamat Datang!" | Dokumen `users/{uid}` belum ada untuk akun itu | Keluar lalu masuk sekali dengan versi terbaru; profil dibuat saat masuk |
| Laporan hilang setelah refresh | Dokumen tidak pernah tersimpan | Jalankan `flutter run` dan lihat kode kesalahan di layar |
| Halaman 404 saat refresh di `*.web.app` | SPA rewrite tidak terpasang | Pastikan `firebase.json` punya `rewrites "**" → /index.html` |

---

## 8. Tangkapan Layar

Semua tangkapan layar diambil dari aplikasi yang berjalan di Chrome pada
6 Desember 2026 (layar pemohon) dan 31 Desember 2026 (layar pengelola), memakai
data contoh. Tidak ada data pribadi di dalamnya. Berkas berakhiran `-ponsel`
berukuran 390 × 852 (sekitar 20–50 KB per berkas); sisanya 1440 × 900.

### Layar pemohon (1440 × 900)

| Halaman Login | Halaman Beranda |
| --- | --- |
| ![Halaman login](docs/screenshot-login.png) | ![Halaman beranda](docs/screenshot-beranda.png) |

| Form Laporan | Laporan Saya |
| --- | --- |
| ![Form laporan](docs/screenshot-form-laporan.png) | ![Laporan saya](docs/screenshot-laporan-saya.png) |

| Detail Laporan | Keadaan kosong |
| --- | --- |
| ![Detail laporan](docs/screenshot-detail-laporan.png) | ![Keadaan kosong](docs/screenshot-keadaan-kosong.png) |

| Pencarian tanpa hasil |
| --- |
| ![Pencarian tanpa hasil](docs/screenshot-laporan-tidak-cocok.png) |

### Layar pengelola / admin (1440 × 900)

| Ringkasan Bisnis | Persetujuan |
| --- | --- |
| ![Ringkasan bisnis](docs/screenshot-ringkasan-bisnis.png) | ![Persetujuan](docs/screenshot-persetujuan.png) |

| Kelola Ruang |
| --- |
| ![Kelola ruang](docs/screenshot-kelola-ruang.png) |

### Ponsel (390 × 852)

Ditampilkan kecil berjajar seperti galeri, bukan satu gambar penuh per baris,
supaya halaman ini tetap enak dibaca dari ponsel.

| Login | Beranda | Form Laporan | Laporan Saya |
| :---: | :-----: | :----------: | :----------: |
| <img src="docs/screenshot-login-ponsel.png" width="150" alt="Login di ponsel"> | <img src="docs/screenshot-beranda-ponsel.png" width="150" alt="Beranda di ponsel"> | <img src="docs/screenshot-form-laporan-ponsel.png" width="150" alt="Form Laporan di ponsel"> | <img src="docs/screenshot-laporan-saya-ponsel.png" width="150" alt="Laporan Saya di ponsel"> |

| Detail Laporan | Keadaan kosong | Pencarian tanpa hasil | |
| :------------: | :------------: | :-------------------: | :---: |
| <img src="docs/screenshot-detail-laporan-ponsel.png" width="150" alt="Detail Laporan di ponsel"> | <img src="docs/screenshot-keadaan-kosong-ponsel.png" width="150" alt="Keadaan kosong di ponsel"> | <img src="docs/screenshot-laporan-tidak-cocok-ponsel.png" width="150" alt="Pencarian tanpa hasil di ponsel"> | |

Tiga layar pengelola, untuk peran `admin`:

| Ringkasan Bisnis | Persetujuan | Kelola Ruang | |
| :--------------: | :---------: | :----------: | :---: |
| <img src="docs/screenshot-ringkasan-bisnis-ponsel.png" width="150" alt="Ringkasan bisnis di ponsel"> | <img src="docs/screenshot-persetujuan-ponsel.png" width="150" alt="Persetujuan di ponsel"> | <img src="docs/screenshot-kelola-ruang-ponsel.png" width="150" alt="Kelola Ruang di ponsel"> | |

Tampilan ponsel memakai `NavigationBar` di bawah; pada lebar 600 px ke atas
menu berpindah menjadi sidebar maroon di kiri, dan tombol Keluar pindah ke
AppBar di kiri logo profil.

---

## 9. Video Presentasi & Proposal UTS

### Video presentasi

Video 7 menit 15 detik yang mengikuti alur brief UTS: pembuka, masalah dan
pengguna, kebutuhan dan prioritas, rancangan (user flow, sitemap, wireframe),
demo aplikasi yang berjalan di Chrome, lalu rencana teknis dan penutup. Narasi
Bahasa Indonesia dibuat dengan edge-tts; gambar disusun dengan Remotion.

Demo pada video adalah rekaman layar aplikasi sungguhan di Chrome, bukan slide:
login dengan validasi kolom kosong, Beranda dan detail laporan, formulir enam
kolom yang menolak isian kosong, pengisian yang benar (Gedung D5-04, Lainnya,
Rendah, 1 unit), SnackBar hijau saat terkirim, lalu daftar laporan dengan filter
status.

- **Tonton atau unduh:** <https://github.com/wahyuharis03/laporkampus/releases/download/video-uts-final/laporkampus-uts.mp4>
- **Demo saja (2:24, bernarasi):** <https://github.com/wahyuharis03/laporkampus/releases/download/video-uts-final/laporkampus-demo.mp4>
- **Kode sumber video:** [`video-uts/`](video-uts/) — naskah, skrip TTS, skrip
  pemotong rekaman demo, dan komponen tiap adegan
- **Catatan revisi naskah:** [`video-uts/CATATAN-REVISI.md`](video-uts/CATATAN-REVISI.md)

### Proposal ringkas

[`docs/Proposal-UTS-LaporKampus.pdf`](docs/Proposal-UTS-LaporKampus.pdf) memuat
identitas, problem statement, persona, lima user story, kebutuhan fungsional dan
prioritasnya, user flow, sitemap, wireframe beserta tautan Figma, tech stack,
dan rancangan collection Firestore. Sumbernya ada di
[`docs/proposal-uts.html`](docs/proposal-uts.html).

---

## 10. Catatan Tampilan

Mengikuti style guide mini Minggu 4, lalu dirapikan pada Desember 2026 tanpa
mengubah warna primer. Palet tetap dibatasi:

- Primer maroon `#800020`, dengan dua turunannya `#A8143F` dan `#530016` untuk
  gradien kepala halaman dan sidebar
- Latar `#F4F5F8`, teks utama `#161A2B`, teks sekunder `#6B7280`, garis
  `#E8EBF1`, latar isian `#F6F7FA`
- Status: menunggu `#D97706`, selesai `#15803D`, galat `#DC2626`
- Jarak kelipatan 8 (8 / 16 / 24), radius bertingkat: 14 (isian), 20 (kartu),
  26 (panel), tombol utama tinggi 52

Ciri tampilan yang dipakai konsisten:

- **Huruf Plus Jakarta Sans**, bukan Arial. Berkasnya ada di `assets/fonts/`
  (lima bobot, masing-masing sekitar 55 KB setelah dipangkas ke rentang Latin)
  dan lisensinya OFL, disertakan sebagai `OFL.txt`.
- **Kartu tanpa garis**, dipisahkan dari latar oleh bayangan berlapis tiga.
  Satu lapis bayangan terlihat seperti garis kabur; tiga lapis meniru cahaya
  ruangan.
- **Beranda asimetris**: kolom kiri berisi sapuan dan daftar laporan, kolom
  kanan berisi panel ringkasan dengan donat status dan kartu tips. Di bawah
  940 px isi ditumpuk satu kolom dengan empat kartu angka.
- **Gerak halus**: isi muncul bertahap (fade + geser 14 px), angka statistik
  menghitung naik, kartu terangkat saat kursor lewat. Semua animasi berhingga —
  animasi berulang akan membuat `pumpAndSettle()` pada widget test menggantung.
- **Menghormati "kurangi gerak"**: bila pengaturan aksesibilitas sistem meminta
  animasi dikurangi, semua isi langsung tampil pada keadaan akhir.

Ciri lain yang tidak berubah: kepala halaman bergradien maroon, chip status
berbentuk pil dengan titik warna, dan sidebar maroon berisi merek di atas.
Tombol Keluar berada di AppBar, di kiri logo profil.

### Latar abstrak pada halaman masuk dan kepala Beranda

Panel kiri halaman masuk dan kepala halaman Beranda **tidak memakai foto lagi**.
Keduanya memakai latar abstrak yang digambar dengan `CustomPaint`:

- Panel login: dua lingkaran cahaya, tiga busur konsentris di kanan bawah, dan
  jaring titik halus di kiri atas.
- Kepala Beranda: dua lingkaran cahaya dan sepasang busur di sudut kanan.

Semuanya putih beralfa rendah, jadi tidak menambah warna baru pada palet —
cuma memberi kesan bidang yang punya kedalaman. Alasannya foto gedung membuat
teks putih di atasnya sulit dibaca, dan di kepala Beranda foto itu membuat
banner terasa berat. Hiasan ini digambar, bukan berkas gambar, jadi tetap tajam
di semua kerapatan piksel dan tidak menambah ukuran unduhan.

Kalau suatu saat ingin memakai foto lagi, cukup ganti isi `_LatarAbstrak` di
`lib/pages/login_page.dart` dan `_BusurAbstrak` di `lib/pages/beranda_page.dart`
dengan `FotoKampus` (`lib/widgets/foto_kampus.dart`). Berkas
`assets/gambar/kampus.jpg` masih ada di proyek.

---

## 11. Batasan Project

- Flutter + Dart, Firebase paket Spark (tanpa billing account)
- Autentikasi email/password, bukan OTP telepon
- Tanpa Cloud Functions dan payment gateway. Paket dari pub.dev dibatasi pada
  `firebase_core`, `firebase_auth`, dan `cloud_firestore`
- Dua peran: pemohon dan admin. Penetapan admin dilakukan lewat Firebase
  Console, bukan dari dalam aplikasi — itu disengaja, supaya tidak ada celah
  *privilege escalation*
- Belum ada notifikasi (email atau push) saat status laporan berubah; pemohon
  melihat perubahannya ketika membuka aplikasi
- Belum ada unggah foto kerusakan dan belum ada ekspor laporan ke PDF/Excel
- Validasi ke pengguna akhir (tim Sarpras) belum dilakukan

---

## 12. Riwayat Pertemuan

| Minggu | Luaran |
| --- | --- |
| 1 | Ide aplikasi, kanvas, problem statement |
| 2 | Persona, user story, kebutuhan berprioritas, use case inti |
| 3 | User flow, sitemap, prioritas halaman, rancangan navigasi |
| 4 | Wireframe dan style guide mini di Figma |
| 5 | Project Flutter berjalan, repository GitHub, README |
| 6 | Lima halaman terhubung, NavigationBar, data simulasi, keadaan kosong |
| 7 | Form Laporan dengan validasi, SnackBar status, dan state sederhana |
| 8 | UTS: proposal, video presentasi, repository |
| 9 | Firebase Authentication: daftar, masuk, keluar, gerbang status login |
| 10 | Cloud Firestore: koleksi `users`/`ruang`/`laporan`, stream, data master lokasi |
| 11 | CRUD ubah dan hapus: kepemilikan dokumen, `update()` vs `set()`, aturan keamanan |
| 13 | Pencarian, filter status berangka, tata letak responsif, unit test penyaring |
| 14 | Pengujian empat kondisi, Bug Log P0/P1/P2, pemulihan koneksi gagal, test offline |
| 15 | Multi-role pemohon/admin dengan RBAC tiga lapis, dashboard KPI bisnis, alur persetujuan beralasan |

---

## Lisensi & Kredit

Disusun sebagai tugas mata kuliah **Mobile and Web Application Development**,
Program Studi Sistem Informasi, Universitas Stikubank (UNISBANK) Semarang,
semester ganjil 2026/2027. **Tidak ada lisensi terbuka yang diberikan** — hak
cipta tetap pada penulis.

Yang diperbolehkan tanpa bertanya:

- Membaca kode untuk belajar, termasuk menyalin potongan kecil dengan
  menyebutkan sumbernya.
- Menggunakan struktur dokumentasi (`PLAN.md`, `UI_SPEC.md`,
  `CATATAN_MODUL.md`) sebagai pola untuk project lain.

Yang tidak diperbolehkan:

- Mengumpulkan seluruh atau sebagian besar kode ini sebagai tugas orang lain.
- Mengunggah ulang sebagai karya sendiri, dengan atau tanpa perubahan nama.

Berkas `lib/firebase_options.dart` memang berisi `apiKey` Firebase dan ikut
di-commit. Itu bukan kelalaian: kunci tersebut memang dikirim pada setiap
permintaan dari aplikasi web mana pun, dan data dilindungi oleh
`firestore.rules`, bukan oleh kerahasiaan kunci. Yang tidak pernah masuk
repository: password akun, service account key, dan token pribadi.
