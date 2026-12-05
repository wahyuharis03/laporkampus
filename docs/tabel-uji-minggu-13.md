# Tabel Uji Minggu 13 — Pencarian, Filter, dan Tata Letak Responsif

Diuji pada Flutter 3.47.7, Chrome, aplikasi berjalan dengan data contoh
(lihat catatan **Cara mengisi** di bawah).

Susunan kolom mengikuti modul Minggu 13: **#**, **Kasus uji**, **Langkah**,
**Input**, **Hasil yang diharapkan**, **Hasil nyata**.

## Cara mengisi

Enam kasus pertama adalah kasus wajib dari modul. Kolom **Hasil nyata** di
bawah ini diisi dari dua sumber, dan keduanya disebut apa adanya:

- **Uji otomatis** — `flutter test` menjalankan 16 unit test pada fungsi
  penyaring (`test/filter_laporan_test.dart`) dan 4 widget test pada
  sambungannya ke layar (`test/widget_test.dart`, grup *Cari dan saring*).
  Nama test yang membuktikan tiap kasus ditulis di kolom hasil.
- **Tangkapan layar** — [`screenshot-laporan-saya.png`](screenshot-laporan-saya.png),
  [`screenshot-laporan-saya-ponsel.png`](screenshot-laporan-saya-ponsel.png),
  [`screenshot-laporan-tidak-cocok.png`](screenshot-laporan-tidak-cocok.png),
  dan [`screenshot-keadaan-kosong.png`](screenshot-keadaan-kosong.png).

Untuk memeriksa ulang dengan akun sendiri: jalankan `flutter run -d chrome`,
buat tiga laporan dengan status berbeda lewat Firebase Console (Menunggu,
Diproses, Selesai), lalu kerjakan kasus 1–6. Hasil yang ditulis di sini
berlaku sama, karena data contoh memakai tiga laporan dengan status berbeda
pula.

## Persiapan

1. Masuk dengan akun yang sudah punya **minimal tiga laporan**, satu untuk
   tiap status. Status hanya bisa diubah lewat Firebase Console →
   Firestore Database → koleksi `laporan` → field `status`.
2. Buka halaman **Laporan Saya**.
3. Pastikan chip menunjukkan angka: `Semua (3)`, `Menunggu (1)`,
   `Diproses (1)`, `Selesai (1)`.

## Kasus wajib

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 1 | Cari nama ruang | Ketik nama gedung pada bilah cari | `perpustakaan` | Hanya kartu Perpustakaan Lantai 2 yang tampil; kartu lain hilang tanpa memuat ulang halaman | Sesuai. Daftar menyusut dari tiga kartu menjadi satu. Dibuktikan unit test *Mencocokkan nama lokasi tanpa membedakan huruf besar-kecil* dan widget test *Kata kunci menyaring kartu, angka chip tetap lengkap* |
| 2 | Cari kata di dalam deskripsi | Ketik kata yang hanya ada di deskripsi, bukan di lokasi atau kategori | `kursi` | Kartu yang deskripsinya memuat kata itu tampil, walaupun lokasi dan kategorinya tidak mengandung kata tersebut | Sesuai. Unit test *Mencocokkan kata di dalam deskripsi* mengembalikan satu laporan, yaitu yang deskripsinya "Dua kursi baca patah". Pencarian mencakup empat kolom: lokasi, kategori, deskripsi, dan tanggal |
| 3 | Filter status | Tekan chip **Diproses** | Chip `Diproses (1)` | Hanya laporan berstatus Diproses yang tampil; chip berubah maroon dan angka pada semua chip tetap | Sesuai. Widget test *Chip status menyaring tanpa mengubah kata kunci*: kartu tersisa satu, kartu berstatus Menunggu hilang dari layar. Angka chip tidak berubah karena dihitung dari daftar lengkap, bukan hasil saringan |
| 4 | Gabung cari dan filter | Ketik kata kunci, lalu tekan salah satu chip status | `gedung` + chip `Menunggu` | Dua syarat berlaku bersamaan: laporan harus cocok kata kuncinya **dan** berstatus itu | Sesuai. Unit test *Kata kunci dan status harus cocok keduanya* memeriksa tiga kombinasi, termasuk kombinasi yang seharusnya kosong (`kabel` + `Selesai`) |
| 5 | Kata kunci tidak ada | Ketik kata yang tidak ada di laporan mana pun | `kolam renang` | Muncul "Tidak ada laporan yang cocok" dengan petunjuk mengubah kata kunci — **bukan** "Belum ada laporan", karena datanya ada dan hanya tidak lolos saringan | Sesuai. Widget test *Kata kunci tanpa hasil membedakan dua sebab daftar kosong* memastikan pesan "Belum ada laporan" **tidak** muncul. Bukti gambar: [`screenshot-laporan-tidak-cocok.png`](screenshot-laporan-tidak-cocok.png) |
| 6 | Dua ukuran layar | Buka halaman pada 1440 px dan pada 412 px | Lebar jendela 1440 lalu 412 | 1440 px: kartu dua kolom. 412 px: kartu satu kolom, bilah cari dan chip tetap utuh, tidak ada yang terpotong | Sesuai. Widget test *Satu pohon widget, dua tata letak* memeriksa `GridView` pada 1280 px dan `ListView` pada 412 px dari widget yang sama. Bukti gambar: [`screenshot-laporan-saya.png`](screenshot-laporan-saya.png) dan [`screenshot-laporan-saya-ponsel.png`](screenshot-laporan-saya-ponsel.png) |

## Kasus tambahan

| # | Kasus uji | Langkah | Input | Hasil yang diharapkan | Hasil nyata |
| - | --------- | ------- | ----- | --------------------- | ----------- |
| 7 | Huruf besar-kecil dan spasi tepi | Ketik kata kunci dengan huruf besar dan spasi di depan-belakang | `  GEDUNG a  ` | Hasilnya sama dengan `gedung a` | Sesuai. Unit test *Spasi berlebih di tepi kata kunci diabaikan*; aturannya ada di satu tempat (`rapikanKataKunci`), dipakai bilah cari maupun chip |
| 8 | Angka chip tidak menyusut | Saring daftar, lalu perhatikan angka chip | — | Angka tetap `Semua (3)`, `Menunggu (1)`, dan seterusnya, tidak ikut menjadi `(1)` atau `(0)` | Sesuai. Unit test *Angka tidak berubah walaupun daftar sedang disaring*. Perilaku inilah yang membuat chip bisa dipakai memutuskan status mana yang masih ada isinya |
| 9 | Tombol bersihkan pencarian | Ketik sesuatu, lalu tekan ikon silang di ujung bilah cari | `lampu` lalu tombol ✕ | Kotak cari kosong dan seluruh laporan tampil kembali | Sesuai. Ikon hanya muncul saat ada isi, dan menekannya mengosongkan `TextEditingController` sekaligus state kata kunci |
| 10 | Deskripsi panjang tidak meluber | Buka laporan dengan deskripsi lebih dari dua baris pada layar 1440 px | Deskripsi 200 karakter | Kartu tetap setinggi sel grid, deskripsi dipotong dengan elipsis, tidak ada garis kuning "overflow" | Sesuai. Tinggi sel dipatok `mainAxisExtent: 164`, bukan `childAspectRatio`, sehingga tinggi tidak bergantung lebar layar. Deskripsi dibatasi `maxLines: 2` |
| 11 | Chip tetap terbaca di layar sempit | Buka halaman pada 412 px, perhatikan baris chip | Lebar 412 px | Semua chip tetap terlihat; bila tidak cukup, chip turun ke baris berikutnya dan tidak ada yang terpotong di tepi kanan | Sesuai. Chip disusun dengan `Wrap`, bukan baris yang bisa digeser. Pada 412 px, `Selesai (1)` turun ke baris kedua dan tetap terbaca penuh |
| 12 | Tanggal bisa dicari | Ketik potongan tanggal | `des` atau `2026-12-05` | Laporan pada bulan itu tampil | Sesuai. Unit test *Mencocokkan tanggal dalam bentuk tampilan maupun ISO*. Tanggal dicocokkan dalam dua bentuk supaya pengguna bisa mengetik seperti yang tampil di kartu maupun seperti yang tersimpan |
| 13 | Daftar kosong sungguhan | Masuk dengan akun yang belum punya laporan | — | Muncul "Belum ada laporan" dengan `Semua (0)`, bukan "Tidak ada laporan yang cocok" | Sesuai. Bukti gambar: [`screenshot-keadaan-kosong.png`](screenshot-keadaan-kosong.png). Pesan ini hanya muncul saat `semua.isEmpty`, sedangkan pesan pada kasus 5 muncul saat `hasil.isEmpty` |

## Mengapa penyaringan dilakukan di Dart, bukan lewat query

Daftar laporan milik satu pengguna masih kecil — puluhan dokumen, bukan
ribuan — sehingga satu langganan `snapshots()` sudah cukup dan penyaringan
dikerjakan di perangkat. Yang dihindari:

- **Biaya baca berulang.** Query baru setiap kali kata kunci berubah berarti
  satu kali baca per ketikan.
- **Composite index.** Menggabungkan `where('pelaporUid')` dengan filter
  status dan pencarian teks menuntut indeks komposit yang butuh waktu dibuat;
  selama indeks itu belum ada, query gagal dan layar kosong tanpa penjelasan.
- **Pencarian teks.** Firestore tidak punya pencarian "mengandung" untuk teks
  bebas; yang ada hanya awalan kata (`>=` dan `<` pada nilai berikutnya).

Konsekuensinya harus disadari: seluruh dokumen ikut terunduh ke perangkat.
Bila kelak satu pengguna bisa punya ribuan laporan, penyaringan perlu pindah
ke sisi server — dan itu berarti menambah indeks serta biaya baca.

## Catatan pengujian

- **Satu fungsi penyaring untuk dua tempat.** Bilah cari dan chip status
  memanggil `saringLaporan()` yang sama. Kalau aturannya ditulis dua kali,
  cepat atau lambat keduanya berbeda — misalnya chip mengabaikan huruf besar
  tetapi bilah cari tidak.
- **Angka chip wajib dari daftar lengkap.** `hitungStatus()` menerima seluruh
  laporan, bukan hasil saringan. Kalau dihitung dari hasil saringan, angka
  berubah setiap kali filter dipilih dan chip kehilangan gunanya.
- **Dua sebab daftar kosong harus dibedakan.** `semua.isEmpty` (belum ada
  data) dan `hasil.isEmpty` (ada data, tidak lolos saringan) memakai pesan
  berbeda. Menyatukan keduanya membuat pengguna mengira laporannya hilang.
- **Tinggi kartu dipatok, bukan dirasio.** `childAspectRatio` mengikat tinggi
  pada lebar, sehingga kartu meluber di layar sempit dan menyisakan ruang
  kosong besar di layar lebar.
- **Ambang dua kolom diukur dari lebar yang tersedia**, bukan lebar jendela.
  Pada 1440 px dengan sidebar 248 px, ruang untuk daftar hanya sekitar
  1030 px; memakai lebar jendela akan membuat kartu dua kolom terlalu sempit
  di layar 900 px.
- Semua kasus di atas memakai data contoh, bukan data pribadi.
