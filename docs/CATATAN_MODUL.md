# Tempat yang Sengaja Berbeda dari Modul — LaporKampus

Modul praktikum adalah acuan, bukan harga mati. Berkas ini mencatat setiap
tempat aplikasi ini **sengaja menyimpang** dari contoh modul, beserta alasannya
dan risikonya. Tujuannya dua: agar penguji tahu penyimpangan itu keputusan,
bukan kelalaian; dan agar penyimpangan yang ternyata salah tidak diulang.

Ringkasan:

| # | Topik | Modul | Di sini |
| - | ----- | ----- | ------- |
| 1 | Identitas login | Email | NIM diubah menjadi email |
| 2 | Akses data | `FirebaseFirestore.instance` di halaman | Kontrak + pelaksana + tiruan |
| 3 | Autentikasi | Kelas statis | Antarmuka yang dapat disuntik |
| 4 | Aturan bisnis | Di dalam halaman | `lib/domain/` |
| 5 | Ubah dokumen | `set()` | `update()` |
| 6 | Query daftar | `where` + `orderBy` | `where` saja, urut di Dart |
| 7 | Aturan baca `laporan` | Hanya dokumen sendiri | Semua pengguna masuk |
| 8 | Hapus `users` | Satu blok `allow write` | `create/update` dipisah dari `delete` |
| 9 | Lokasi | Dropdown saja | Dropdown + isian manual |
| 10 | Latar halaman | Foto | Digambar dengan `CustomPaint` |
| 11 | Huruf | `google_fonts` | Berkas lokal |
| 12 | Navigasi setelah login | `pushReplacement` | Tidak ada Navigator |
| 13 | Header cache Hosting | Cukup `/index.html` | Perlu `/` juga |

---

## 1. Identitas login memakai NIM, bukan email

**Modul:** `signInWithEmailAndPassword(email: ..., password: ...)` dengan
kolom email.

**Di sini:** kolom menerima NIM atau email. NIM diubah menjadi
`<nim>@laporkampus.app` oleh `emailDariIdentitas()` di
`layanan/auth_layanan.dart`.

**Alasan:** identitas mahasiswa adalah NIM; memaksa mereka mengingat email
tambahan menambah satu langkah tanpa manfaat. Domain `laporkampus.app` tidak
pernah menerima surat — verifikasi email tidak dipakai.

**Risiko:** bila kelak verifikasi email atau reset password lewat surat
diaktifkan, alamat `@laporkampus.app` tidak bisa dikirimi apa pun. Saat itu
terjadi, pengguna harus diminta memasang email asli lebih dulu.

## 2. Akses data lewat kontrak, bukan langsung di halaman

**Modul:** halaman memanggil `FirebaseFirestore.instance.collection(...)`
langsung di dalam `initState` atau `build`.

**Di sini:** halaman hanya mengenal `LayananData`
(`layanan/layanan_data.dart`). Ada tiga berkas per layanan: kontrak,
pelaksana Firestore, dan tiruan memori.

**Alasan:** contoh modul menghubungi jaringan saat widget test berjalan,
sehingga test gagal atau menggantung. Dengan tiruan, 106 test berjalan tanpa
Firebase sama sekali. Pola ini juga yang membuat halaman bisa diperiksa
dengan `grep`:

```bash
grep -rn "firebase_auth\|cloud_firestore" lib/pages/   # harus kosong
```

**Risiko:** satu lapisan tambahan untuk dibaca. Untuk aplikasi tiga halaman,
ini berlebihan; untuk aplikasi yang harus diuji, ini yang membuat pengujian
mungkin.

## 3. Autentikasi sebagai antarmuka

**Modul:** kelas dengan method statis yang memanggil `FirebaseAuth.instance`.

**Di sini:** `abstract class AuthLayanan` dengan dua pelaksana —
`AuthFirebase` (aplikasi) dan `AuthMemori` (test). Keduanya dibagikan lewat
`LingkupData`.

**Alasan:** bentuk statis membuat alur masuk dan keluar **tidak mungkin
diuji**: tidak ada cara mengganti pelaksana dengan tiruan. Sampai Desember 2026
tombol Keluar tidak punya satu pun test. Sekarang ada sembilan.

**Risiko:** `AuthMemori` harus meniru perilaku Firebase dengan cukup baik.
Dua hal yang ditiru: NIM dan email menuju akun yang sama, dan pesan kredensial
salah tidak membedakan "belum terdaftar" dari "password salah".

## 4. Aturan bisnis di `lib/domain/`

**Modul:** pemeriksaan kepemilikan ditulis di dalam halaman, atau tidak
ditulis sama sekali dan hanya mengandalkan Security Rules.

**Di sini:** `pastikanBolehDiubah()` dan `pastikanTidakDuplikat()` tinggal di
`lib/domain/aturan_laporan.dart`, dipakai bersama oleh `LayananFirestore` dan
`LayananMemori`.

**Alasan:** materi Minggu 11 menyebut aturan yang sama ditulis di kode dan di
Security Rules. Kalau keduanya berbeda, pengguna melihat pesan yang tidak
sesuai dengan penolakan server. Satu sumber membuat keduanya mustahil
berbeda.

## 5. `update()` untuk mengubah, bukan `set()`

**Modul:** beberapa contoh memakai `set()` untuk menyimpan perubahan.

**Di sini:** `ubahLaporan()` memakai `ref.update()` dengan
`kePetaPerubahan()` — hanya field yang boleh diubah.

**Alasan:** `set()` tanpa `merge` menimpa dokumen utuh, sehingga `pelaporUid`,
`status`, dan `dibuatPada` hilang. Security Rules akan menolak penulisan itu,
tetapi pesan yang muncul membingungkan ("ditolak server") padahal sebabnya
adalah cara menyimpan.

## 6. `where` tanpa `orderBy`

**Modul:** `where(...).orderBy('dibuatPada', descending: true)`.

**Di sini:** hanya `where('pelaporUid', isEqualTo: uid)`, lalu diurutkan di
Dart.

**Alasan:** menggabungkan `where` dan `orderBy` pada kolom berbeda menuntut
indeks komposit. Indeks itu butuh beberapa menit dibuat, dan selama itu layar
gagal dengan `failed-precondition`. Untuk data sekelas aplikasi ini,
pengurutan di klien tidak terasa.

**Risiko:** seluruh dokumen milik pengguna diunduh sebelum diurutkan. Kalau
suatu saat satu pengguna punya ribuan laporan, batas `limit()` dan indeks
komposit perlu dipasang.

## 7. Aturan baca `laporan` lebih terbuka

**Modul:** `allow read: if request.auth.uid == resource.data.pelaporUid`.

**Di sini:** `allow read: if request.auth != null`.

**Alasan:** pemeriksaan laporan ganda bertanya "apakah ruang, kategori, dan
tanggal ini sudah dilaporkan **siapa pun**?". Dengan aturan modul, pertanyaan
itu gagal `permission-denied`, sehingga laporan kedua lolos tanpa diperiksa.
Isolasi tampilan tetap dijaga oleh query `where(pelaporUid == uid)` dan oleh
aturan tulis yang ketat.

**Risiko:** pengguna yang membuka konsol browser dapat membaca laporan orang
lain. Isi laporan bukan data sensitif (lokasi dan jenis kerusakan), tetapi ini
perdagangan yang harus disadari. Alternatif yang lebih ketat: memindahkan
pemeriksaan duplikat ke Cloud Function — tidak tersedia di paket Spark.

## 8. `users`: `create/update` dipisah dari `delete`

**Modul:** satu blok `allow write: if request.auth.uid == uid &&
request.resource.data.nama.size() > 0`.

**Di sini:** `create, update` memeriksa `request.resource.data.nama`,
sedangkan `delete` punya blok sendiri.

**Alasan:** pada operasi hapus, `request.resource` bernilai `null`. Syarat
yang membacanya selalu gagal, sehingga penghapusan profil ditolak **tanpa
pesan yang jelas**. Ini jenis kesalahan yang sulit dilacak karena aturannya
tampak benar.

## 9. Lokasi bisa diisi manual

**Modul:** dropdown berisi daftar ruang tetap.

**Di sini:** dropdown sembilan ruang, ditambah opsi **Lainnya** yang membuka
kolom teks. Id-nya dibuat oleh `idLokasiManual()` menjadi `manual-<slug>`.

**Alasan:** pelapor tidak selalu menemukan ruangnya di daftar — gedung baru,
ruang tanpa nomor, atau area bersama. Tanpa opsi ini, laporan yang paling
mendesak justru tidak bisa dikirim.

**Risiko:** penulisan lokasi menjadi tidak seragam, persis gejala ke-3 pada
problem statement. Dibatasi dengan aturan minimal 5 karakter dan penyaringan
slug, tetapi tidak sepenuhnya hilang.

## 10. Latar halaman digambar, bukan foto

**Modul:** gambar aset sebagai latar.

**Di sini:** `CustomPaint` — `_LatarAbstrak` di halaman login, `_BusurAbstrak`
di kepala Beranda.

**Alasan:** foto gedung membuat teks putih di atasnya sulit dibaca dan terasa
berat. Hiasan yang digambar tetap tajam di semua kerapatan piksel dan tidak
menambah ukuran unduhan. Berkas `assets/gambar/kampus.jpg` masih disimpan
kalau sewaktu-waktu ingin dipakai lagi.

## 11. Huruf dari berkas lokal

**Modul:** `google_fonts` (pada beberapa contoh).

**Di sini:** Plus Jakarta Sans di `assets/fonts/`, didaftarkan di
`pubspec.yaml`.

**Alasan:** `google_fonts` mengunduh huruf saat aplikasi dibuka. Pada jaringan
lambat, teks sempat tampil dengan huruf pengganti lalu berganti — terlihat
berkedip. Berkas lokal juga membuat aplikasi tetap benar saat luring.

## 12. Tidak ada `Navigator` setelah login berhasil

**Modul:** `Navigator.pushReplacement` menuju Beranda setelah login.

**Di sini:** halaman login tidak memindahkan apa pun. `CekStatusLogin`
mendengarkan `statusLogin` dan memilih halaman yang sesuai.

**Alasan:** dengan `pushReplacement`, tombol Back pada web bisa kembali ke
halaman login meski pengguna sudah masuk. Dengan gerbang, keadaan halaman
selalu diturunkan dari keadaan sesi — satu sumber kebenaran.

**Risiko:** halaman login tidak bisa dipakai berdiri sendiri tanpa
`LingkupData`. Itu memang disengaja; widget test membungkusnya lewat
`LaporKampusApp`.

## 13. Header `no-cache` untuk `/`, bukan hanya `/index.html`

**Modul/tutorial:** aturan header didaftarkan pada `/index.html`.

**Di sini:** `firebase.json` mendaftarkan **keduanya**, `/` dan
`/index.html`, plus `flutter_service_worker.js`.

**Alasan:** Firebase mencocokkan header pada **jalur yang diminta**, bukan
hasil rewrite. Pengunjung membuka `/`, bukan `/index.html`, sehingga aturan
itu tidak pernah terpakai dan halaman utama tetap di-cache satu jam. Akibat
nyata: setelah versi baru diterbitkan, pengunjung masih melihat versi lama.

**Risiko bila salah:** sulit didiagnosis, karena semua berkas tampak benar dan
`curl` ke `/index.html` menunjukkan header yang tepat.
