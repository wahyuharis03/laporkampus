# Menyiapkan Firebase dari Nol — LaporKampus

Panduan memasang ulang seluruh layanan Firebase bila project lama hilang,
akun berganti, atau aplikasi dipasang di komputer lain. Ditulis berdasarkan
project yang benar-benar berjalan (`laporkampus-af3b5`), bukan contoh umum.

Perkiraan waktu: 20–30 menit. Tidak perlu kartu kredit — semua yang dipakai
di sini termasuk paket **Spark**.

---

## 0. Yang akan dipasang

| Layanan | Dipakai untuk | Wajib? |
| ------- | ------------- | ------ |
| Authentication (Email/Password) | Login dengan NIM | Ya |
| Cloud Firestore | `users`, `ruang`, `laporan` | Ya |
| Hosting | Alamat `*.web.app` | Ya, bila ingin dibuka daring |

---

## 1. Membuat project

1. Buka <https://console.firebase.google.com>.
2. **Add project** → nama bebas, mis. `laporkampus`.
3. Google Analytics boleh dimatikan; aplikasi ini tidak memakainya.
4. Tunggu sampai project siap, lalu buka project tersebut.

Catat **Project ID** (bukan nama tampilan). Contoh di proyek ini:
`laporkampus-af3b5`. Project ID tidak bisa diubah setelah dibuat.

## 2. Mendaftarkan aplikasi web

1. Klik ikon **`</>`** (Web) pada halaman ringkasan project.
2. Beri nama, mis. `laporkampus-web`. **Jangan** centang Firebase Hosting
   pada langkah ini — hosting dipasang terpisah di bagian 6.
3. Firebase menampilkan objek `firebaseConfig`. Biarkan tab ini terbuka.

## 3. Menulis konfigurasi ke proyek

Cara paling aman adalah lewat FlutterFire, karena ia menulis berkas yang
formatnya benar untuk setiap platform:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --platforms=web --project=<project-id-anda>
```

Perintah itu menulis `lib/firebase_options.dart`. Kalau berhasil,
`DefaultFirebaseOptions.sudahDikonfigurasi` bernilai `true` dan aplikasi
langsung berjalan.

**Bila menulis manual**, ganti nilai contoh di `lib/firebase_options.dart`
dengan isi `firebaseConfig` dari langkah 2. Aplikasi sengaja menolak berjalan
selama masih ada nilai `GANTI-...`, dan menampilkan halaman petunjuk alih-alih
layar putih.

> **Catatan keamanan.** `apiKey` Firebase bukan rahasia. Kunci itu ikut
> terkirim pada setiap permintaan dari aplikasi web mana pun, dan data
> dilindungi oleh Security Rules — bukan oleh kerahasiaan kunci. Yang tidak
> boleh masuk repository: password akun, service account key, dan token
> pribadi.

## 4. Mengaktifkan Authentication

1. Menu **Authentication** → **Get started**.
2. Tab **Sign-in method** → aktifkan **Email/Password**.
3. Tab **Settings** → **Authorized domains**. Pastikan berisi:
   - `localhost`
   - `<project-id>.web.app`
   - `<project-id>.firebaseapp.com`

`localhost` wajib ada untuk `flutter run -d chrome`. Kalau domain tidak
terdaftar, login gagal dengan `auth/unauthorized-domain` — pesan yang
sengaja sudah diterjemahkan di `layanan/pesan_galat.dart`.

**Tidak perlu** menambahkan domain sendiri: alamat `web.app` otomatis
diizinkan, itulah salah satu alasan hosting dipasang di Firebase.

## 5. Membuat Firestore dan memasang aturan

1. Menu **Firestore Database** → **Create database**.
2. Pilih lokasi, mis. `asia-southeast2` (Jakarta). **Lokasi tidak bisa
   diubah setelah dibuat.**
3. Pilih **Start in production mode**.
4. Buka tab **Rules**, tempel seluruh isi `firestore.rules` dari repository,
   lalu **Publish**.

Aturan itu bukan tempelan: isinya menegakkan kepemilikan dokumen, status awal
`Menunggu`, tiga field audit yang tidak boleh berubah, dan sejak Minggu 15
peran pengguna (RBAC). Penjelasan tiap blok ada sebagai komentar di dalam
berkasnya.

### Menetapkan admin

Sejak Minggu 15 ada dua peran. Setiap akun baru otomatis `pemohon`, dan
**tidak ada cara menjadi admin dari dalam aplikasi** — itu disengaja, supaya
tidak ada celah *privilege escalation*. Menetapkan admin dilakukan sekali
per akun, dari Console:

1. Pastikan akun tersebut sudah pernah masuk, agar dokumen `users/{uid}`-nya
   ada.
2. Buka **Firestore Database** → koleksi `users`.
3. Pilih dokumen yang ID-nya sama dengan UID akun (terlihat di tab
   **Authentication**).
4. Ubah field `peran` dari `pemohon` menjadi `admin`, lalu **Update**.
5. Muat ulang aplikasi. Akun itu langsung masuk ke antarmuka pengelola.

Untuk mengembalikannya menjadi pemohon, ubah field yang sama kembali ke
`pemohon`. Perubahan ini tidak dapat dilakukan dari dalam aplikasi, karena
`firestore.rules` membandingkan `peran` baru dengan nilai lamanya.

### Koleksi dibuat sendiri

Tidak perlu membuat koleksi secara manual. Ketiganya terbentuk saat dipakai:

| Koleksi | Kapan terbentuk |
| ------- | --------------- |
| `users` | Saat pengguna pertama mendaftar atau masuk |
| `ruang` | Saat Form Laporan pertama dibuka — sembilan dokumen diisi sekali |
| `laporan` | Saat laporan pertama dikirim |

Pengisian `ruang` hanya berjalan bila koleksinya **kosong**. Kalau suatu saat
data master perlu diubah, ubah lewat Console, jangan menghapus koleksinya.
Sejak Minggu 15 aturan keamanan mengizinkan pengelola mengubah **satu** field
saja, yaitu `tersedia`; nama, gedung, dan lantai tetap hanya bisa diubah
lewat Console.

## 6. Memasang Hosting

```bash
npm install -g firebase-tools
firebase login
```

Lalu dari akar proyek:

```bash
flutter build web --release
firebase deploy --only hosting
```

Berkas `firebase.json` dan `.firebaserc` sudah ada di repository, jadi tidak
ada yang perlu disiapkan. Isinya:

- `public: build/web` — hasil `flutter build web`
- rewrite semua jalur ke `/index.html` — supaya URL dalam aplikasi tidak 404
- `index.html` dan `flutter_service_worker.js` disajikan `no-cache`
- gambar dan huruf di-cache 7 hari
- `*.symbols` dikecualikan agar 6 MB berkas debug tidak ikut terunggah

Hasilnya: **<https://laporkampus-af3b5.web.app>**.

### Bila `firebase login` memakai alur kode

Firebase CLI 15 mencetak Session ID dan tautan `auth.firebase.tools`, lalu
keluar. Tautan itu berisi token yang **kedaluwarsa dalam hitungan menit**.
Buka segera, setujui, lalu jalankan:

```bash
firebase login <kode-otorisasi>
```

Kalau muncul `Unable to verify client`, tautannya kedaluwarsa — ulangi
`firebase login` untuk membuat tautan baru.

## 7. Memeriksa hasilnya

```bash
# Halaman utama harus 200 dan berjudul LaporKampus
curl -s -o /dev/null -w "%{http_code}\n" https://<project-id>.web.app/
curl -s https://<project-id>.web.app/ | grep -o "<title>[^<]*</title>"

# Header cache: "/" harus no-cache
curl -s -D - -o /dev/null https://<project-id>.web.app/ | grep -i cache-control
```

Di browser, buka aplikasinya lalu:

1. Daftar akun baru dengan NIM (mis. `23.01.55.0003`).
2. Periksa di Console → Authentication: muncul akun dengan email
   `23.01.55.0003@laporkampus.app`.
3. Periksa di Console → Firestore: dokumen `users/{uid}` berisi `nama`.
4. Kirim satu laporan, lalu pastikan dokumennya muncul di `laporan` dengan
   `status: "Menunggu"` dan `dibuatPada` terisi.

## 8. Bila ada yang gagal

| Gejala | Sebab | Tindakan |
| ------ | ----- | -------- |
| Halaman "Firebase belum tersambung" | `firebase_options.dart` masih berisi `GANTI-` | Jalankan `flutterfire configure` |
| `api-key-not-valid` | `apiKey` salah | Salin ulang `firebaseConfig` |
| `operation-not-allowed` | Email/Password belum aktif | Authentication → Sign-in method |
| `configuration-not-found` | Menu Authentication belum pernah dibuka | Buka sekali, lalu ulangi |
| `unauthorized-domain` | Domain belum terdaftar | Authentication → Settings → Authorized domains |
| `permission-denied` saat membaca | `firestore.rules` belum di-Publish | Tempel ulang, Publish |
| `permission-denied` saat admin memutuskan laporan | Aturan lama masih terpasang, atau `peran` akun bukan `admin` | `firebase deploy --only firestore:rules`; periksa `users/{uid}.peran` |
| `permission-denied` saat pemohon mengirim laporan | Aturan lama belum mengenal `catatanAdmin` | Sama: terbitkan `firestore.rules` terbaru |
| `No targets in firebase.json match` saat deploy | `firebase.json` tanpa blok `firestore` | Tambahkan `"firestore": {"rules": "firestore.rules"}` |
| `SERVICE_DISABLED` / layar berputar | Firestore belum dibuat | Firestore → Create database |
| `failed-precondition` | Butuh indeks komposit | Buka tautan pada log, buat sekali |
| Halaman putih setelah deploy | Cache lama | Ctrl+Shift+R; pastikan `/` ber-`no-cache` |

Aplikasi sudah menerjemahkan kode-kode di atas menjadi kalimat Indonesia lewat
`layanan/pesan_galat.dart`, jadi yang terlihat di layar biasanya sudah berupa
petunjuk, bukan kode mentah. Kode aslinya tetap ditampilkan kecil di bawah
pesan saat dijalankan dengan `flutter run`.

## 9. Kuota paket Spark

| Sumber daya | Batas harian |
| ----------- | ------------ |
| Transfer Hosting | 360 MB |
| Penyimpanan Hosting | 10 GB |
| Baca Firestore | 50.000 |
| Tulis Firestore | 20.000 |
| Pengguna Auth | Tanpa batas untuk email/password |

Satu kunjungan pertama mengunduh sekitar 1,2 MB (setelah brotli; `main.dart.js`
turun dari 3 MB menjadi 679 KB). Jadi kira-kira 300 kunjungan per hari —
cukup untuk demo kuliah, tetapi satu kelas yang membuka bersamaan bisa
mendekati batas.
