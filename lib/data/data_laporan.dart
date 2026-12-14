/// Model data LaporKampus.
///
/// Sejak Minggu 10 data disimpan di Cloud Firestore, bukan lagi di list
/// memori. Perubahan yang menyertainya: setiap laporan punya [id] sebagai
/// alamat dokumen, [pelaporUid] sebagai pemilik, dan [dibuatPada] sebagai
/// jejak waktu.
///
/// [lokasi] sengaja disalin dari [Ruang] ke dokumen laporan. Firestore tidak
/// punya JOIN, jadi nama ruang disimpan apa adanya agar layar daftar cukup
/// sekali baca (materi Minggu 10: denormalisasi).
library;

import 'package:cloud_firestore/cloud_firestore.dart';

class Laporan {
  const Laporan({
    this.id = '',
    required this.pelaporUid,
    required this.ruangId,
    required this.lokasi,
    required this.kategori,
    required this.urgensi,
    required this.tanggal,
    required this.jumlahUnit,
    required this.deskripsi,
    required this.status,
    this.catatanAdmin = '',
    this.dibuatPada,
    this.diubahPada,
  });

  /// ID dokumen di Firestore. Kosong bila laporan belum disimpan.
  final String id;

  /// UID pemilik laporan. Dipakai aturan keamanan dan filter per pengguna.
  final String pelaporUid;

  /// ID ruang pada koleksi `ruang`.
  final String ruangId;

  /// Nama ruang yang disalin saat laporan dibuat.
  final String lokasi;

  final String kategori;
  final String urgensi;
  final DateTime tanggal;
  final int jumlahUnit;
  final String deskripsi;
  final String status;

  /// Catatan pengelola saat memutuskan laporan.
  ///
  /// Wajib berisi alasan saat status menjadi [statusDitolak], supaya
  /// pemohon tahu mengapa laporannya tidak dikerjakan dan tidak mengirim
  /// ulang laporan yang sama. Untuk status lain boleh kosong.
  final String catatanAdmin;

  /// Diisi server, bukan aplikasi, supaya jamnya tidak bisa dipalsukan.
  final DateTime? dibuatPada;
  final DateTime? diubahPada;

  /// Hanya laporan berstatus Menunggu yang boleh diubah atau dihapus
  /// pemiliknya (materi Minggu 11 slide 9-10).
  bool get bisaDiubah => status == statusMenunggu;

  /// Benar bila laporan sudah diputuskan pengelola, apa pun keputusannya.
  ///
  /// Dipakai layar admin untuk memisahkan antrean dari riwayat.
  bool get sudahDiputuskan =>
      status == statusDiproses ||
      status == statusSelesai ||
      status == statusDitolak;

  Laporan salin({
    String? id,
    String? pelaporUid,
    String? ruangId,
    String? lokasi,
    String? kategori,
    String? urgensi,
    DateTime? tanggal,
    int? jumlahUnit,
    String? deskripsi,
    String? status,
    String? catatanAdmin,
    DateTime? dibuatPada,
    DateTime? diubahPada,
  }) {
    return Laporan(
      id: id ?? this.id,
      pelaporUid: pelaporUid ?? this.pelaporUid,
      ruangId: ruangId ?? this.ruangId,
      lokasi: lokasi ?? this.lokasi,
      kategori: kategori ?? this.kategori,
      urgensi: urgensi ?? this.urgensi,
      tanggal: tanggal ?? this.tanggal,
      jumlahUnit: jumlahUnit ?? this.jumlahUnit,
      deskripsi: deskripsi ?? this.deskripsi,
      status: status ?? this.status,
      catatanAdmin: catatanAdmin ?? this.catatanAdmin,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      diubahPada: diubahPada ?? this.diubahPada,
    );
  }

  /// Peta untuk dokumen baru.
  ///
  /// `dibuatPada` tidak ikut di sini karena diisi `FieldValue.serverTimestamp()`
  /// oleh layanan, bukan oleh pemanggil.
  Map<String, dynamic> kePetaBaru() {
    return <String, dynamic>{
      'pelaporUid': pelaporUid,
      'ruangId': ruangId,
      'lokasi': lokasi,
      'kategori': kategori,
      'urgensi': urgensi,
      'tanggal': tanggalIso(tanggal),
      'jumlahUnit': jumlahUnit,
      'deskripsi': deskripsi,
      'status': status,
      // Selalu ditulis, walau kosong. Kalau field ini hanya muncul saat
      // admin memutuskan, aturan keamanan harus menerima dua bentuk
      // dokumen yang berbeda; menulisnya sejak awal membuat bentuknya
      // seragam.
      'catatanAdmin': catatanAdmin,
    };
  }

  /// Peta untuk `update()`.
  ///
  /// Sengaja TIDAK memuat `status`, `pelaporUid`, dan `dibuatPada`: ketiganya
  /// field audit yang harus bertahan. Karena `update()` hanya menyentuh field
  /// yang disebut, ketiganya otomatis utuh (materi Minggu 11 slide 8).
  Map<String, dynamic> kePetaPerubahan() {
    return <String, dynamic>{
      'ruangId': ruangId,
      'lokasi': lokasi,
      'kategori': kategori,
      'urgensi': urgensi,
      'tanggal': tanggalIso(tanggal),
      'jumlahUnit': jumlahUnit,
      'deskripsi': deskripsi,
    };
  }

  factory Laporan.dariPeta(String id, Map<String, dynamic> peta) {
    return Laporan(
      id: id,
      pelaporUid: (peta['pelaporUid'] as String?) ?? '',
      ruangId: (peta['ruangId'] as String?) ?? '',
      lokasi: (peta['lokasi'] as String?) ?? '',
      kategori: (peta['kategori'] as String?) ?? '',
      urgensi: (peta['urgensi'] as String?) ?? '',
      tanggal: tanggalDariIso((peta['tanggal'] as String?) ?? ''),
      jumlahUnit: (peta['jumlahUnit'] as num?)?.toInt() ?? 0,
      deskripsi: (peta['deskripsi'] as String?) ?? '',
      status: (peta['status'] as String?) ?? statusMenunggu,
      catatanAdmin: (peta['catatanAdmin'] as String?) ?? '',
      dibuatPada: _keWaktu(peta['dibuatPada']),
      diubahPada: _keWaktu(peta['diubahPada']),
    );
  }
}

DateTime? _keWaktu(Object? nilai) {
  if (nilai is Timestamp) return nilai.toDate();
  if (nilai is DateTime) return nilai;
  return null;
}

/// Satu ruang kampus. Menjadi isi dropdown lokasi pada form laporan.
///
/// Dibuat sebagai koleksi sendiri supaya lokasi tidak berupa teks bebas:
/// "Gedung A", "gedung a", dan "Gedung A Lt.2" tidak bisa
/// dikelompokkan tim Sarpras.
class Ruang {
  const Ruang({
    required this.idRuang,
    required this.namaRuang,
    required this.gedung,
    required this.lantai,
    this.tersedia = true,
  });

  final String idRuang;
  final String namaRuang;
  final String gedung;
  final String lantai;

  /// Benar bila ruang sedang dapat dipakai.
  ///
  /// Sejak Minggu 15 pengelola bisa menandai ruang yang sedang diperbaiki,
  /// sehingga pelapor tahu tempat itu belum bisa dipakai. Nilai bawaannya
  /// benar supaya dokumen ruang lama (yang belum punya field ini) tetap
  /// terbaca sebagai tersedia, tanpa perlu migrasi data.
  final bool tersedia;

  Ruang salin({bool? tersedia}) {
    return Ruang(
      idRuang: idRuang,
      namaRuang: namaRuang,
      gedung: gedung,
      lantai: lantai,
      tersedia: tersedia ?? this.tersedia,
    );
  }

  Map<String, dynamic> kePeta() {
    return <String, dynamic>{
      'namaRuang': namaRuang,
      'gedung': gedung,
      'lantai': lantai,
      'tersedia': tersedia,
    };
  }

  factory Ruang.dariPeta(String id, Map<String, dynamic> peta) {
    return Ruang(
      idRuang: id,
      namaRuang: (peta['namaRuang'] as String?) ?? id,
      gedung: (peta['gedung'] as String?) ?? '',
      lantai: (peta['lantai'] as String?) ?? '',
      tersedia: (peta['tersedia'] as bool?) ?? true,
    );
  }
}

/// Isi awal koleksi `ruang`. Dipakai sekali saat koleksi masih kosong.
///
/// Satuannya gedung, bukan nomor ruang. Alasannya: pelapor belum tentu hafal
/// nomor ruang di tiap lantai, sedangkan gedungnya selalu diketahui. Kalau
/// nomor ruangnya perlu disebut, pelapor memakai opsi "Lainnya" pada form.
///
/// Perpustakaan dipecah per lantai karena hanya gedung itu yang jumlah
/// lantainya diketahui pasti.
const List<Ruang> daftarRuangAwal = <Ruang>[
  Ruang(
    idRuang: 'GEDUNG-A',
    namaRuang: 'Gedung A',
    gedung: 'Gedung A',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-B',
    namaRuang: 'Gedung B',
    gedung: 'Gedung B',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-C',
    namaRuang: 'Gedung C',
    gedung: 'Gedung C',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-D',
    namaRuang: 'Gedung D',
    gedung: 'Gedung D',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-E',
    namaRuang: 'Gedung E',
    gedung: 'Gedung E',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-F',
    namaRuang: 'Gedung F',
    gedung: 'Gedung F',
    lantai: '',
  ),
  Ruang(
    idRuang: 'GEDUNG-G',
    namaRuang: 'Gedung G',
    gedung: 'Gedung G',
    lantai: '',
  ),
  Ruang(
    idRuang: 'PERPUS-1',
    namaRuang: 'Perpustakaan Lantai 1',
    gedung: 'Perpustakaan',
    lantai: '1',
  ),
  Ruang(
    idRuang: 'PERPUS-2',
    namaRuang: 'Perpustakaan Lantai 2',
    gedung: 'Perpustakaan',
    lantai: '2',
  ),
];

/// Pilihan dropdown pada form. Dibatasi supaya istilah konsisten.
const List<String> daftarKategori = <String>[
  'Listrik',
  'Air & Sanitasi',
  'Furnitur',
  'Jaringan & Internet',
  'Lainnya',
];

const List<String> daftarUrgensi = <String>[
  'Rendah',
  'Sedang',
  'Tinggi',
];

/// Status yang dipakai di seluruh aplikasi.
///
/// Empat status, dua di antaranya keputusan pengelola. [statusDitolak]
/// ditambahkan pada Minggu 15 bersama peran admin: tanpa status itu,
/// laporan yang tidak akan dikerjakan menggantung selamanya di "Menunggu",
/// dan pemohon mengira laporannya masih diantre.
const String statusMenunggu = 'Menunggu';
const String statusDiproses = 'Diproses';
const String statusSelesai = 'Selesai';
const String statusDitolak = 'Ditolak';

const List<String> daftarStatus = <String>[
  statusMenunggu,
  statusDiproses,
  statusSelesai,
  statusDitolak,
];

/// Format tanggal ringkas tanpa paket tambahan, mis. "30 Okt 2026".
String formatTanggal(DateTime tanggal) {
  const namaBulan = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${tanggal.day} ${namaBulan[tanggal.month - 1]} ${tanggal.year}';
}

/// Tanggal disimpan sebagai teks `YYYY-MM-DD`, bukan Timestamp.
///
/// Alasannya: laporan hanya butuh tanggal (tanpa jam), dan pemeriksaan
/// duplikat membandingkan tanggal dengan `isEqualTo`. Teks membuat
/// perbandingan itu pasti, tanpa selisih zona waktu.
String tanggalIso(DateTime tanggal) {
  final String bulan = tanggal.month.toString().padLeft(2, '0');
  final String hari = tanggal.day.toString().padLeft(2, '0');
  return '${tanggal.year.toString().padLeft(4, '0')}-$bulan-$hari';
}

/// Mengubah lokasi yang diketik pengguna menjadi pengenal yang stabil.
///
/// Dipakai saat pengguna memilih "Lainnya" pada kolom ruang, karena lokasi
/// itu tidak ada di koleksi `ruang` sehingga tidak punya id sendiri.
///
/// Bentuknya disamakan supaya pemeriksaan laporan ganda tetap bekerja:
/// "Gedung D - Ruang D303" dan "gedung d - ruang d303" menghasilkan id yang
/// sama, jadi dua orang yang melaporkan tempat yang sama tetap terdeteksi
/// sebagai duplikat.
String idLokasiManual(String nama) {
  final String rapi = nama
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return 'manual-$rapi';
}

/// Penanda bahwa sebuah laporan memakai lokasi yang diisi manual.
bool idLokasiManualTerpakai(String ruangId) => ruangId.startsWith('manual-');

DateTime tanggalDariIso(String iso) {
  final List<String> bagian = iso.split('-');
  if (bagian.length != 3) return DateTime.now();
  return DateTime(
    int.tryParse(bagian[0]) ?? 1970,
    int.tryParse(bagian[1]) ?? 1,
    int.tryParse(bagian[2]) ?? 1,
  );
}

/// Ringkasan jumlah laporan untuk kartu di Beranda.
/// [status] null berarti menghitung seluruh laporan.
int hitungLaporan(List<Laporan> data, {String? status}) {
  if (status == null) return data.length;
  return data.where((Laporan l) => l.status == status).length;
}
