# Spesifikasi Antarmuka — LaporKampus

Token warna, tipografi, komponen, dan tata letak. Semua nilai di sini diambil
dari `lib/theme/app_theme.dart` dan halaman yang memakainya — bukan
rancangan yang belum dikerjakan.

---

## 1. Palet

Warna dibatasi pada satu keluarga maroon ditambah netral. Tidak ada warna
kedua sebagai aksen; penekanan dibuat dengan bobot huruf dan jarak.

| Token | Nilai | Dipakai untuk |
| ----- | ----- | ------------- |
| `maroon` | `#800020` | Warna primer, tombol utama, ikon aktif |
| `maroonGelap` | `#530016` | Ujung gelap gradien |
| `maroonCerah` | `#A8143F` | Ujung terang gradien |
| `latarHalaman` | `#F4F5F8` | Latar halaman |
| `teksUtama` | `#161A2B` | Judul dan isi |
| `teksSekunder` | `#6B7280` | Keterangan, label, tanggal |
| `garisNetral` | `#E8EBF1` | Garis pemisah tipis |
| `isianLatar` | `#F6F7FA` | Latar kolom isian |

Warna status, hanya untuk chip dan ikon:

| Status | Token | Nilai |
| ------ | ----- | ----- |
| Menunggu | `warnaMenunggu` | `#D97706` |
| Diproses | `maroon` | `#800020` |
| Selesai | `warnaBerhasil` | `#15803D` |
| Gagal | `warnaGalat` | `#DC2626` |

**Gradien.** `gradienMaroon` dari `maroonCerah` → `maroon` → `maroonGelap`,
arah kiri atas ke kanan bawah, berhenti di `0 / 0.55 / 1`. Dipakai pada panel
login, kepala Beranda, dan lencana lambang.

`gradienRail` (sidebar) lebih gelap: `#6E001C` → `#4C0014`, arah tegak, supaya
isi halaman tetap menjadi titik terang.

## 2. Tipografi

Plus Jakarta Sans, lima bobot (400/500/600/700/800), berkas di `assets/fonts/`
dan didaftarkan di `pubspec.yaml`. **Tidak memakai `google_fonts`** karena
paket itu mengunduh huruf saat aplikasi dibuka; kalau jaringan lambat, teks
sempat tampil dengan huruf pengganti lalu berganti — terlihat berkedip.

| Peran | Ukuran | Bobot | Spasi huruf |
| ----- | ------ | ----- | ----------- |
| Judul halaman (AppBar) | 18 | 700 | -0.3 |
| Judul kepala (Beranda) | 22 / 26 | 800 | -0.7 |
| Judul kartu besar | 24 | 700 | -0.6 |
| Nama aplikasi di kartu login | 25 | 800 | -0.5 |
| Isi | 14 | 400 | — |
| Keterangan | 12–13 | 400 | — |
| Label kolom | 13 | 600 | — |

Tinggi baris ditulis eksplisit pada gaya yang panjang (`height: 1.5–1.7`).
Plus Jakarta Sans punya ascender lebih tinggi daripada Arial; tanpa angka ini
jarak antarbaris berubah-ubah mengikuti metrik huruf.

## 3. Jarak dan sudut

Jarak mengikuti kelipatan 8.

| Token | Nilai |
| ----- | ----- |
| `jarakKecil` | 8 |
| `jarakSedang` | 16 |
| `jarakBesar` | 24 |

| Token | Nilai | Dipakai untuk |
| ----- | ----- | ------------- |
| `radiusHero` | 26 | Kepala halaman, panel besar |
| `radiusKartu` | 20 | Kartu laporan, panel ringkasan |
| `radiusIsian` | 14 | Kolom isian, tombol |

## 4. Bayangan

Kartu memakai tiga lapis bayangan, bukan satu. Satu lapis terlihat seperti
garis kabur; tiga lapis meniru cahaya ruangan: tipis untuk tepi, sedang untuk
kedalaman, lebar untuk kesan mengambang.

```dart
bayanganKartu = [
  BoxShadow(color: 0x0A111827, blur: 2,  offset: (0, 1)),
  BoxShadow(color: 0x0F111827, blur: 14, offset: (0, 6)),
  BoxShadow(color: 0x08111827, blur: 40, offset: (0, 20)),
]
```

`bayanganAngkat` dipakai saat kursor di atas kartu — lebih dalam dan lebih
jauh, sehingga kartu terasa terangkat tanpa berubah ukuran.

Kartu **tidak memakai garis tepi**. Pemisahan dibuat oleh bayangan dan jarak.

## 5. Komponen

### Tombol utama

`FilledButton` tinggi 52 px, radius 14, latar maroon, teks putih, ikon panah
di kanan. Saat memproses, isinya diganti `CircularProgressIndicator` 22 px
dan tombol dinonaktifkan.

Di atas latar maroon (kepala Beranda) tombolnya dibalik: latar putih, teks
maroon, tinggi 48 px.

### Kolom isian

Latar `isianLatar`, tanpa garis tepi, radius 14, ikon di kiri, padding
16 × 18. Pesan galat muncul di bawah kolom dan bingkainya berubah merah —
bukan SnackBar, karena pesan harus menempel pada kolom yang salah.

### Chip status

Berbentuk pil, tinggi isi 22 px, latar warna status dengan alfa 0.10, teks
berwarna status, titik 6 px di kiri. Teks selalu satu kata: Menunggu,
Diproses, Selesai.

### Keadaan kosong

Ikon 44 px dalam lingkaran beralfa 0.06, judul 15 px bobot 700, penjelasan
13 px, dan tombol tindakan bila ada. Setiap daftar punya keadaan kosong yang
**membedakan sebabnya**: belum pernah melapor, versus hasil pencarian kosong.

### Kartu laporan

Latar putih, radius 20, padding 14, ikon 42 px di kiri, lokasi 14.5 px bobot
700, baris kedua `kategori • tanggal` 12 px, chip status di kanan, lalu
chevron. Tinggi tetap supaya daftar tidak bergoyang saat status berubah.

## 6. Tata letak responsif

| Lebar | Navigasi | Beranda | Laporan Saya |
| ----- | -------- | ------- | ------------ |
| < 600 px | NavigationBar bawah, 2 tujuan | Satu kolom | Satu kolom |
| 600–939 px | NavigationRail 248 px, label | Satu kolom | Satu kolom |
| ≥ 940 px | idem | Dua kolom asimetris (isi + 304 px) | Dua kolom bila ≥ 860 px isi |

Ambang yang dipakai di kode:

| Ambang | Arti |
| ------ | ---- |
| 600 px | Sidebar menggantikan NavigationBar |
| 700 px | Kartu ringkasan Beranda boleh berdampingan |
| 860 px | Laporan Saya boleh dua kolom |
| 900 px | Login boleh dua panel |
| 940 px | Beranda boleh dua kolom |
| 620 px | Judul kepala Beranda naik dari 22 ke 26 px |
| 380 px | Pita login ponsel memendek dari 236 ke 216 px |

Lebar isi dibatasi: Beranda 1000 px, Laporan Saya 1040 px, kartu login 440 px.
Judul AppBar memakai `tepiJudul()` agar sejajar dengan kolom isi, bukan
menempel di tepi layar pada monitor lebar.

**Menu, urutan, istilah, dan warna tidak berubah antar-ukuran.** Yang berubah
hanya susunan dan kepadatan.

## 7. Gerak

Semua animasi **berhingga** dan berkumpul di `lib/widgets/gerak.dart`:
`Muncul` (geser 14 px + pudar, 420 ms, jeda bertingkat per indeks),
`AngkaBerjalan`, dan `KartuAngkat`.

Tidak ada shimmer, pulse, atau marquee. Alasannya bukan selera: widget test
memakai `pumpAndSettle()`, dan animasi tanpa akhir membuat fungsi itu
menunggu sampai batas waktu habis. Pengguna yang mengaktifkan "kurangi gerak"
di sistem langsung melihat keadaan akhir.

## 8. Hiasan abstrak

Panel login dan kepala Beranda memakai latar abstrak yang **digambar**
(`CustomPaint`), bukan berkas gambar:

- `_LatarAbstrak` (login): dua lingkaran cahaya, tiga busur konsentris di
  kanan bawah, jaring titik yang luntur di kiri atas.
- `_BusurAbstrak` (Beranda): dua lingkaran cahaya dan sepasang busur.

Semuanya putih beralfa 0.04–0.16. Tidak menambah warna baru pada palet, tetap
tajam di semua kerapatan piksel, dan tidak menambah ukuran unduhan.

## 9. Aksesibilitas

- Kontras teks utama terhadap latar putih 15:1; teks sekunder 4.9:1.
- Teks putih di atas maroon memakai alfa minimal 0.78 untuk isi, 1.0 untuk
  judul — di bawah itu kontrasnya tidak lolos.
- Setiap `IconButton` punya `tooltip` (mis. "Keluar", "Tampilkan password").
- Keadaan kosong selalu berupa teks, bukan hanya ikon.
- Target sentuh minimal 44 px; tombol utama 48–52 px.
