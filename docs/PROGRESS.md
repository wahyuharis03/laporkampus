# Catatan Kemajuan — LaporKampus

Log kemajuan per tugas, **ditulis menurun** (terbaru di atas). Berkas ini
hanya ditambah, tidak pernah ditulis ulang: entri lama dibiarkan apa adanya
walau kemudian ternyata salah, dan koreksinya ditulis sebagai entri baru.
Dengan begitu jejak keputusan tetap terbaca.

Status: `selesai` · `berjalan` · `tertunda`

---

## Ringkasan per milestone

| Pekan | Fokus | Status | Luaran utama |
| ----- | ----- | ------ | ------------ |
| 1–2 | Masalah, persona, user story | selesai | Problem statement, 5 user story, MoSCoW |
| 3–4 | Alur, sitemap, wireframe | selesai | 5 halaman, navigasi, style guide mini |
| 5–6 | Kerangka aplikasi | selesai | Repo, README, tema, data simulasi |
| 7 | Form dan validasi | selesai | Enam kolom, pesan per kolom, SnackBar |
| 8 | UTS | selesai | Proposal, PDF, video 6 menit |
| 9 | Firebase Authentication | selesai | Daftar, masuk, keluar, gerbang sesi |
| 10 | Cloud Firestore | selesai | Tiga koleksi, stream, data master |
| 11 | CRUD ubah/hapus | selesai | Kepemilikan, field audit, Security Rules |
| 13 | Pencarian, filter, responsif | selesai | Saring 4 kolom, chip berangka, 70 test |
| 14 | Pengujian & Bug Log | selesai | 4 bug jalur gagal diperbaiki, 76 test |
| 15 | Multi-role, KPI, persetujuan | selesai | RBAC 3 lapis, 6 KPI, 106 test |
| — | Publikasi dan perapian | selesai | `web.app`, autentikasi dapat diuji |

---

## 2026-12-31 — Aturan keamanan sampai ke server, layar pengelola difoto

**Status:** selesai · commit `b9acac0`, `d7971ad`

Multi-role sudah berjalan di kode sejak 14 Desember, tetapi baru pada
tanggal ini dicoba di Firebase sungguhan — dan gagal. Dua temuan baru
masuk `BUG_LOG.md`:

- **BUG-05 (P0)** — `firebase.json` tidak punya blok `firestore`, sehingga
  `firebase deploy --only hosting,firestore:rules` gagal diam-diam dan
  aturan RBAC tidak pernah sampai ke server. Admin ditolak saat memutuskan
  laporan, pemohon ditolak saat mengirim laporan (aturan lama belum
  mengenal `catatanAdmin`). Diperbaiki, lalu rules di-Publish; alur
  Pemohon → Admin → Pemohon berjalan di Firebase.
- **BUG-06 (P2)** — pesan `permission-denied` hanya menyebut kepemilikan
  laporan, padahal yang ditolak bisa admin. Kalimatnya kini menyebut ketiga
  sebab.

Dua test pengunci ditambahkan (`firebase.json` dan kalimat galat), sehingga
jumlah test menjadi 104.

**Tangkapan layar pengelola.** Tiga layar admin dipotret pada 1440 × 900
dan 390 × 852 dengan harness pratinjau berparameter URL, memakai
`LayananMemori` sehingga tidak menyentuh Firebase. README mendapat bagian
baru untuk ketiganya.

**Kartu KPI di ponsel.** Sekalian ditemukan saat memeriksa tangkapan layar:
kartu KPI berlebar tetap 244 px, sehingga pada layar 412 px hanya mengisi
separuh baris. Sekarang lebarnya mengikuti ruang yang tersedia.

**Pencarian antrean.** Layar Persetujuan mendapat kotak cari yang memakai
ulang `saringLaporan()` dari `lib/utils/filter_laporan.dart` (lokasi,
kategori, deskripsi, tanggal), jadi aturannya sama persis dengan pencarian
pemohon. Daftar kosong karena kata kunci dibedakan dari antrean yang memang
kosong. Dua widget test ditambahkan; jumlah test menjadi 106.

---

## 2026-12-14 — Multi-role, dashboard bisnis, dan alur persetujuan

**Status:** selesai

Minggu 15 menutup celah yang paling mahal: aplikasi sebelumnya satu sisi.
Status "Menunggu" tidak pernah diputuskan siapa pun, dan pengelola tidak
punya data kinerja. Sekarang ada dua peran dengan antarmuka berbeda.

**Data.** `users` mendapat field `peran` (`pemohon`/`admin`), `laporan`
mendapat `catatanAdmin` dan status keempat `Ditolak`, `ruang` mendapat
`tersedia`. Semua pembacaannya memakai nilai bawaan, jadi dokumen lama
tetap terbaca tanpa migrasi.

**RBAC tiga lapis.** `GerbangPeran` memilih antarmuka; `pastikanKeputusanSah`
di lapisan domain menolak keputusan tidak sah; `firestore.rules` memeriksa
peran di server lewat `adalahAdmin()`. Peran tidak dapat dipilih saat
mendaftar — pendaftaran selalu menghasilkan `pemohon`, dan penetapan admin
dilakukan lewat Firebase Console.

**Dashboard bisnis.** `lib/utils/metrik_bisnis.dart` berisi fungsi murni
yang menghitung empat KPI, utilisasi per ruang, dan kesehatan aset. Halaman
tidak menghitung apa pun sendiri, sehingga angka di layar dan di laporan
tidak mungkin berbeda cara menghitungnya.

**Alur persetujuan.** Menunggu → Diproses → Selesai, atau → Ditolak dengan
alasan minimal 5 karakter. Selesai dan Ditolak bersifat final, baik di
lapisan domain maupun di Rules. Alasan penolakan tampil kembali di halaman
Detail pemohon.

Dua bug ditemukan saat pengujian fitur ini, keduanya di kode yang baru
ditulis dan bukan di kode lama:

- `TextEditingController` pada dialog penolakan dibuang setelah `showDialog`
  selesai, padahal dialognya masih beranimasi menutup. Gejalanya
  "A TextEditingController was used after being disposed", dan di aplikasi
  sungguhan layar merah saat pengguna menekan Batal. Diperbaiki dengan
  memindahkan dialog menjadi widget berstatus sendiri yang membuang
  pengendalinya di `dispose()`.
- Isi dialog meluber saat ruang layar pendek. Diperbaiki dengan
  `SingleChildScrollView`.

102 test (dari 76), lalu 104 setelah dua test pengunci BUG-05 dan
BUG-06. `flutter analyze` bersih.


## 2026-12-14 — Empat bug jalur gagal dan Bug Log Minggu 14

**Status:** selesai

Audit kondisi uji keempat ("koneksi gagal") menemukan bahwa LaporKampus
hanya teruji di jalur normal. Penyebabnya bukan kelalaian pengujian, tetapi
perangkat ujinya: `LayananMemori` tidak punya cara untuk gagal, sehingga
keadaan galat mustahil ditulis sebagai test. Empat temuan, semuanya di
jalur gagal, rinciannya di [`BUG_LOG.md`](BUG_LOG.md).

- `KeadaanKosong` menerima `labelAksi` dan `onAksi`, sehingga keadaan galat
  bisa punya tombol pemulihan. Sebelumnya layar galat Laporan Saya hanya
  berisi kalimat: pengguna yang kehilangan sinyal terkurung tanpa jalan
  keluar
- `LayananMemori` menerima `gagalMuat`, `gagalTulis`, dan
  `aturSimulasiGagal()`. Galat tiruannya meniru `FirebaseException` berkode
  `unavailable`, jadi pesan yang muncul di test sama persis dengan pesan
  yang dilihat pengguna sungguhan
- `_muatUlang()` di Beranda kini membuat ulang langganan nama pengguna juga;
  dulu sapaan tertinggal di "Selamat Datang!" setelah koneksi pulih
- Panel ringkasan di Beranda tidak lagi digambar saat galat. Sebelumnya
  pada layar lebar ia menampilkan donat berangka nol, yang terbaca sebagai
  "belum ada laporan" padahal artinya "gagal memuat"

Grup test baru `Kondisi koneksi gagal` berisi 6 widget test yang menguji
**pemulihan**, bukan hanya munculnya pesan galat.

76 test (dari 70). `flutter analyze` bersih.

Satu hal dicatat apa adanya: `ValueKey(_percobaan)` dipasang, tetapi
melepasnya **tidak** membuat test pemulihan gagal — `LayananData` selalu
mengembalikan objek stream baru, dan `StreamBuilder` sudah berlangganan
ulang saat objeknya berganti. Kunci itu dipertahankan sebagai penjaga bila
kelak layanan menyimpan stream di cache, bukan sebagai perbaikan bug.


## 2026-12-06 — Gambar ponsel diperkecil dan disusun berjajar

**Status:** selesai

Gambar ponsel 412 × 900 terasa terlalu besar saat README dibuka dari ponsel:
satu gambar memakan lebar penuh, dan berkasnya 60–100 KB.

- Ukuran disamakan dengan acuan: **390 × 852**, rasio asli dipertahankan
- Disimpan sebagai palet 256 warna **dengan dithering**; tanpa dithering
  gradien maroon menjadi bergaris-garis. Hasil: 21–52 KB per berkas
- README memakai tabel empat kolom dengan `width="150"`, jadi ketujuh gambar
  tampil berjajar seperti galeri, bukan satu per baris
- Gambar layar lebar ikut dioptimalkan tanpa mengubah piksel: 812 → 762 KB

Catatan: 412 px tetap dipakai sebagai lebar pengujian tata letak (lihat
`tabel-uji-minggu-13.md`); yang berubah hanya ukuran berkas gambarnya.

## 2026-12-06 — Tangkapan layar ponsel, seluruh gambar disegarkan

**Status:** selesai

Repository hanya punya satu tangkapan layar ponsel (Laporan Saya), sedangkan
tujuh sisanya 1440 × 900. Ditambah tujuh versi 412 × 900 dengan akhiran
`-ponsel`, dan **seluruh** gambar layar lebar ikut dipotret ulang.

Alasannya bukan kerapian: gambar lama masih menampilkan tombol Keluar di dasar
sidebar, yang sudah dipindah ke AppBar pada commit `c452890`. Membiarkannya
berarti README memperlihatkan antarmuka yang tidak ada lagi.

Perubahan kecil yang diperlukan agar keadaan tertentu bisa dipotret:

- `LaporanSayaPage.kataKunciAwal` dan `HalamanUtama.kataKunciAwal`, mengikuti
  pola `indeksAwal` yang sudah ada. Keadaan "pencarian tanpa hasil" hanya
  muncul setelah pengguna mengetik, jadi tanpa parameter ini tidak bisa
  ditangkap. Satu widget test baru menjaga perilakunya.

Harness pratinjau membaca mode dari URL (`?mode=`), bukan `dart-define`,
sehingga tujuh halaman bisa dipotret dari satu build. Berkasnya sementara dan
tidak ikut di-commit.

70 test (dari 69).

## 2026-12-06 — Autentikasi menjadi antarmuka yang dapat diuji

**Status:** selesai · commit `e99d919`

Temuan saat membandingkan struktur dengan repository teman: halaman ternyata
sudah tidak menyentuh Firestore sejak Minggu 10. Yang masih bocor adalah
autentikasi — `AuthLayanan` berupa kelas statis yang memanggil
`FirebaseAuth.instance` langsung, sehingga alur masuk dan keluar tidak mungkin
diuji.

- `auth_layanan.dart` → kontrak saja, ditambah `PenggunaAuth` dan `GalatAuth`
- `auth_firebase.dart` dan `auth_memori.dart` sebagai dua pelaksana
- `LingkupData` membagikan `auth` bersama `layanan`
- `lib/domain/aturan_laporan.dart`: aturan bisnis keluar dari berkas kontrak
- 69 test (dari 60); sembilan test baru untuk sesi dan login
- Tampilan dibuktikan tidak berubah: 0 dari 1.296.000 piksel berbeda

## 2026-12-06 — Latar abstrak, tombol Keluar pindah, login ponsel

**Status:** selesai · commit `c452890`

- Panel kiri login: foto gedung → latar abstrak `CustomPaint`
- Tombol Keluar: dari dasar sidebar → AppBar, di kiri logo profil
- Kepala Beranda: foto dihapus, gradien maroon polos
- Login ponsel: pita maroon + kartu putih yang menimpa pitanya
- Nama universitas ditulis sebagai teks (dulu hanya terbaca dari foto)

## 2026-12-05 — Publikasi ke Firebase Hosting

**Status:** selesai · commit `8d3cd46`

- `firebase.json`: `public: build/web`, rewrite SPA, `*.symbols` dikecualikan
- Header `no-cache` untuk `/` **dan** `/index.html` — aturan pada `/index.html`
  saja tidak terpakai, karena Firebase mencocokkan jalur yang diminta
- Metadata halaman keluar dari bawaan template (judul, deskripsi, Open Graph)
- Situs hidup di <https://laporkampus-af3b5.web.app>
- Ditemukan: build produksi tidak bisa diverifikasi visual di sandbox, karena
  `Firebase.initializeApp()` menunggu SDK yang tidak selesai dimuat. Dibuktikan
  dengan uji pembanding — build yang sama disajikan lokal juga putih polos.

## 2026-12-05 — Pencarian, filter berangka, tata letak responsif

**Status:** selesai · commit `843d9c5`

- Pencarian mencakup empat kolom: lokasi, kategori, deskripsi, tanggal
- Chip status berangka; angka dihitung dari daftar lengkap, bukan hasil saring
- Dua keadaan kosong dibedakan: belum pernah melapor vs pencarian kosong
- Beranda dua kolom asimetris (isi + 304 px) di atas 940 px
- Unit test penyaring dipisah ke `test/filter_laporan_test.dart`

## 2026-12-05 — Tampilan diperbarui

**Status:** selesai · commit `e8e7f64`

Huruf Plus Jakarta Sans, kartu tanpa garis berbayangan tiga lapis, Beranda dua
kolom dengan donat status dan kartu tips, sidebar maroon. Arah desain ini
kemudian disetujui pemilik project dan dijadikan acuan.

## 2026-12-01 — Tampilan maroon dan tangkapan layar baru

**Status:** selesai · commit `337c416`

Gradien maroon, sidebar, kartu ringkasan, dan tangkapan layar ulang. Sebelumnya
aplikasi memakai warna bawaan Material 3 tanpa identitas.

## 2026-11-30 — CRUD ubah dan hapus, aturan keamanan

**Status:** selesai · commit `8da8fb2` … `2ac706d`

- `update()` dengan `kePetaPerubahan()`, bukan `set()` yang menimpa dokumen
- `pastikanBolehDiubah()`: pemilik dan status `Menunggu`
- `pastikanTidakDuplikat()`: ruang + kategori + tanggal, abaikan `Selesai`
- `firestore.rules`: kepemilikan, status awal, tiga field audit
- Tabel uji CRUD 11 kasus, termasuk bukti field audit utuh dari sisi server

**Keputusan yang perlu dicatat:** aturan baca `laporan` dibuka untuk semua
pengguna masuk, karena pemeriksaan duplikat harus membaca lintas pengguna.
Isolasi tampilan dijaga oleh query `where(pelaporUid == uid)`. Alasan
lengkapnya di `CATATAN_MODUL.md` bagian 7.

## 2026-11-30 — Data master ruang per gedung

**Status:** selesai · commit `6c8356c`

Daftar ruang diubah dari per-nomor-ruang menjadi per gedung (7 gedung + 2
lantai perpustakaan). Pelapor belum tentu hafal nomor ruang; kalau perlu
spesifik, dipakai opsi isian manual.

## 2026-11-09 — Firebase Authentication

**Status:** selesai · commit `b068cb2` … `c287993`

- NIM diubah menjadi `<nim>@laporkampus.app`; kolom menerima keduanya
- Gerbang `CekStatusLogin` tanpa `Navigator`
- Tabel uji login 9 kasus, termasuk temuan `invalid-credential`
- Aplikasi berhenti lebih awal bila `firebase_options.dart` masih berisi nilai
  contoh, agar tidak tampak seolah password pengguna yang salah

## 2026-11-05 — UTS

**Status:** selesai

Proposal HTML + PDF, video presentasi 6 menit bernarasi, repository lengkap.

## 2026-10-30 — Kerangka aplikasi

**Status:** selesai · commit `4e80f37` … `fbf675a`

Inisialisasi project, tema style guide, data simulasi, Lima halaman
(Login, Beranda, Form, Laporan Saya, Detail), `NavigationBar` →
`NavigationRail`, widget test pertama.

---

## Yang belum selesai

| Item | Sebab | Rencana |
| ---- | ----- | ------- |
| Unggah foto kerusakan (F-10) | Butuh Firebase Storage; kuota dan aturan tambahan | Setelah UAS |
| Validasi ke pengguna | Belum ada waktu dan akses ke tim Sarpras | Setelah UAS |
| Indeks komposit | Sengaja dihindari; pengurutan di klien | Bila data membesar |
