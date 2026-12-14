# Bug Log LaporKampus — Minggu 14

Catatan bug yang **ditemukan, diperbaiki, dan dikunci dengan test** pada
Fase Validate. Berbeda dari tabel uji pada `docs/tabel-uji-*.md` yang
mendokumentasikan perilaku yang benar, berkas ini mendokumentasikan
perilaku yang **salah** beserta jejak perbaikannya.

Diuji pada Flutter 3.47.7, Chrome, 14 Desember 2026.

## Ringkasan

| ID | Prioritas | Berkas | Gejala singkat |
|---|---|---|---|
| BUG-01 | P1 · Tinggi | `lib/pages/laporan_saya_page.dart`, `lib/widgets/keadaan_kosong.dart` | Layar galat tanpa jalan keluar — pengguna terkurung |
| BUG-02 | P1 · Tinggi | `lib/layanan/layanan_memori.dart` | Kondisi koneksi gagal tidak bisa diuji sama sekali |
| BUG-03 | P2 · Sedang | `lib/pages/beranda_page.dart` | Sapaan tidak pulih setelah koneksi kembali |
| BUG-04 | P2 · Sedang | `lib/pages/beranda_page.dart` | Ringkasan berangka nol saat galat, terbaca sebagai "belum ada laporan" |

Skala prioritas mengikuti materi Minggu 14 slide 9: **P0** memblokir
penggunaan, **P1** mengganggu alur utama tetapi masih ada jalan lain,
**P2** mengganggu keterbacaan atau kenyamanan.

Tidak ada bug P0 pada audit ini. Yang ditemukan semuanya berada di
**jalur gagal**, bukan jalur normal — sama seperti temuan pada kode contoh
RoomBook, yang sudah lulus 33 test tetapi tetap punya empat celah.

---

## BUG-01 · P1 · Layar galat Laporan Saya tanpa jalan keluar

**Berkas:** `lib/pages/laporan_saya_page.dart`,
`lib/widgets/keadaan_kosong.dart`

**Masalah.** `_isi()` sudah memeriksa `snapshot.hasError` dan menampilkan
`KeadaanKosong` berisi pesan galat. Tetapi `KeadaanKosong` hanya punya
`ikon`, `pesan`, dan `petunjuk` — tidak ada cara memberi tombol. Akibatnya
pengguna yang kehilangan sinyal melihat kalimat "Gagal memuat laporan"
tanpa satu pun tindakan yang bisa diambil. Satu-satunya cara pulih adalah
menutup aplikasi, dan itu pun tidak menjamin berhasil.

**Langkah reproduksi.**

1. Jalankan `flutter run -d chrome`, masuk, lalu buka halaman Laporan Saya.
2. Buka DevTools → tab Network → ubah throttling menjadi **Offline**.
3. Muat ulang halaman (F5) dan masuk kembali.
4. Layar menampilkan "Gagal memuat laporan" beserta pesan koneksi, tanpa
   tombol apa pun.
5. Sambungkan kembali jaringan. Layar **tetap** bergeming: stream yang
   sudah berakhir dengan galat tidak pernah dibuka lagi.

**Perbaikan.** Dua perubahan yang saling melengkapi:

- `KeadaanKosong` menerima `labelAksi` dan `onAksi`. Tombol hanya digambar
  bila keduanya terisi, supaya tidak pernah ada tombol mati. Keadaan
  "belum ada laporan" dan "tidak ada yang cocok" tetap memakai widget yang
  sama tanpa tombol.
- `LaporanSayaPage` mendapat `_cobaLagi()` yang membuat stream baru dan
  menaikkan `_percobaan`, lalu `StreamBuilder` diberi
  `key: ValueKey<int>(_percobaan)`.

**Test pengunci.** `Kondisi koneksi gagal › Laporan Saya menampilkan galat
dan pulih lewat Coba lagi`. Test ini tidak berhenti pada munculnya pesan
galat; ia mematikan simulasi gagal, menekan "Coba lagi", lalu memastikan
chip status ikut terisi kembali — bukti bahwa snapshot benar-benar berisi
data, bukan sekadar layar galat yang disembunyikan.

---

## BUG-02 · P1 · Kondisi koneksi gagal tidak bisa diuji

**Berkas:** `lib/layanan/layanan_memori.dart`

**Masalah.** Ini bukan gejala yang dilihat pengguna, melainkan celah pada
perangkat uji — dan justru inilah sebab BUG-01, BUG-03, dan BUG-04 bisa
lolos sampai sekarang. `LayananMemori` selalu berhasil: tidak ada satu pun
cara membuatnya gagal. Akibatnya kondisi uji keempat dari materi Minggu 14
("koneksi gagal") tidak mungkin diuji otomatis, sehingga seluruh pengujian
tanpa sadar hanya mencakup *happy path* — anti-pola pertama pada slide 14.

**Langkah reproduksi.**

1. Coba tulis widget test yang mengharapkan keadaan galat dengan
   menyuntikkan `LayananMemori()`.
2. Tidak ada parameter apa pun yang membuat `streamLaporanSaya()` atau
   `tambahLaporan()` gagal. Test semacam itu mustahil ditulis.

**Perbaikan.** `LayananMemori` menerima `gagalMuat` dan `gagalTulis`, plus
`aturSimulasiGagal()` untuk mengubahnya di tengah pengujian. Galat yang
dilempar adalah `GalatSimulasiKoneksi`, yang teksnya meniru
`FirebaseException` berkode `unavailable` — kode yang sama dengan yang
dilempar Firestore saat jaringan putus. Dengan begitu `pesanDariGalat()`
menghasilkan kalimat yang **persis sama** dengan yang dilihat pengguna
sungguhan, bukan kalimat karangan yang hanya hidup di dalam test.

**Test pengunci.** Seluruh grup `Kondisi koneksi gagal` (6 widget test)
bergantung pada kemampuan ini.

---

## BUG-03 · P2 · Sapaan tidak pulih setelah koneksi kembali

**Berkas:** `lib/pages/beranda_page.dart`

**Masalah.** `_muatUlang()` hanya membuat ulang `_stream` (daftar laporan),
tidak `_nama` (stream nama pengguna). Ketika jaringan putus, kedua stream
gagal. Setelah pengguna menekan "Coba lagi", daftar laporan pulih tetapi
sapaan tetap "Selamat Datang!" sampai halaman dibangun ulang — pengguna
yang sudah punya nama mendapati dirinya diperlakukan seperti pengguna baru.

**Langkah reproduksi.**

1. Masuk dengan akun yang sudah punya `nama` di koleksi `users`.
2. DevTools → Network → Offline, lalu muat ulang halaman.
3. Sambungkan jaringan dan tekan "Coba lagi".
4. Daftar laporan muncul kembali, tetapi sapaan masih "Selamat Datang!".

**Perbaikan.** `_muatUlang()` kini membuat ulang kedua langganan sekaligus.
Alasannya ditulis di kode: gangguan jaringan yang membuat daftar gagal juga
membuat sapaan gagal, jadi keduanya harus dipulihkan bersama.

**Test pengunci.** `Kondisi koneksi gagal › Beranda menampilkan galat dan
pulih lewat Coba lagi`. Test ini memeriksa dua hal setelah tombol ditekan:
daftar laporan kembali muncul **dan** sapaan berubah menjadi
"Halo, Mahasiswa Uji". Asersi kedua itu yang mengunci BUG-03 — sudah
dibuktikan dengan melepas perbaikan `_nama` lalu menjalankan test: asersi
tersebut gagal dengan pesan "Found 0 widgets with text Halo, Mahasiswa Uji".

---

## BUG-04 · P2 · Ringkasan berangka nol saat galat

**Berkas:** `lib/pages/beranda_page.dart`

**Masalah.** Pada susunan bertumpuk (ponsel), baris ringkasan sudah
disembunyikan saat galat lewat syarat `if (galat == null)`. Pada susunan
dua kolom (layar lebar), `_PanelRingkasan` tetap digambar tanpa syarat.
Karena `snapshot.data` bernilai kosong saat galat, panel itu menampilkan
donat dan angka **nol** — yang terbaca sebagai "belum ada laporan",
padahal artinya "gagal memuat". Dua keadaan yang sangat berbeda bagi
pengguna, dan yang pertama membuat orang mengira datanya hilang.

**Langkah reproduksi.**

1. Buka Beranda pada jendela selebar ≥ 940 px (susunan dua kolom).
2. DevTools → Network → Offline, muat ulang.
3. Panel kanan tetap menampilkan "Ringkasan" dengan angka 0 di semua baris,
   berdampingan dengan kotak galat di kolom kiri.

**Perbaikan.** Panel ringkasan dan jarak di bawahnya hanya digambar bila
`galat == null`, sehingga perilakunya kini sama dengan susunan ponsel.

**Test pengunci.** `Kondisi koneksi gagal › Layar lebar tidak menampilkan
ringkasan nol saat galat` — menguji galat pada susunan dua kolom, bukan
hanya pada ponsel, lalu memastikan panel kembali muncul setelah pulih.

---

## Cakupan empat kondisi uji

Materi Minggu 14 mewajibkan minimal lima test case yang menyentuh keempat
kondisi. Sebarannya pada berkas test:

| Kondisi | Test yang membuktikan |
|---|---|
| Input benar | `Beranda dan form › Form valid menyimpan laporan lewat layanan`; `Ubah laporan`; `Hapus laporan` |
| Input salah | `Beranda dan form › Kirim form kosong menampilkan pesan kesalahan tiap kolom`; `Jumlah unit nol ditolak`; `Aturan akun` |
| Data kosong | `Cari dan saring` (pesan "Belum ada laporan" vs "Tidak ada laporan yang cocok"); `Lokasi manual` |
| Koneksi gagal | Grup `Kondisi koneksi gagal` — 6 widget test |

Rincian kasus per fitur ada di `docs/tabel-uji-login.md`,
`docs/tabel-uji-crud.md`, dan `docs/tabel-uji-minggu-13.md`.

---

## Catatan jujur: `ValueKey` tidak menyembuhkan apa pun di sini

Materi Minggu 14 slide 11 menyatakan bahwa `setState` biasa tanpa
`ValueKey(_percobaan)` tidak cukup untuk memulihkan `StreamBuilder` yang
sudah gagal. Pada kode LaporKampus, pernyataan itu **tidak terbukti**:
`LayananData` selalu mengembalikan objek stream baru pada setiap pemanggilan,
dan `StreamBuilder` sudah membuka langganan baru begitu objek `stream`
berubah. Saya membuktikannya dengan melepas kunci itu dan menjalankan
kembali test pemulihan — test tetap lulus.

`ValueKey` tetap dipasang, tetapi dengan alasan yang berbeda dan ditulis
apa adanya di kode: kunci itu membuat pemulihan tidak **bergantung** pada
detail bahwa layanan selalu mengembalikan objek baru. Bila kelak
`LayananData` menyimpan stream di cache, kunci inilah yang menjaga tombol
"Coba Lagi" tetap bekerja.

Alasan ini dicatat supaya tidak ada klaim yang lebih besar daripada
bukti — kesalahan yang sama bentuknya dengan menulis hash commit karangan
pada dokumentasi.
