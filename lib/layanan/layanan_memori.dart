import 'dart:async';

import '../data/data_laporan.dart';
import '../data/data_pengguna.dart';
import '../domain/aturan_keputusan.dart';
import '../domain/aturan_laporan.dart';
import 'layanan_data.dart';

/// Kegagalan koneksi buatan, dipakai untuk menguji keadaan offline.
///
/// Teksnya sengaja meniru `FirebaseException` dengan kode `unavailable`,
/// karena itulah yang dilempar Firestore saat jaringan putus. Dengan begitu
/// [pesanDariGalat] memetakan galat tiruan ini ke kalimat yang **persis
/// sama** dengan yang dilihat pengguna sungguhan — bukan kalimat karangan
/// yang hanya hidup di dalam test.
///
/// Kelas ini tidak menyentuh Firebase sama sekali, jadi aman diimpor
/// berkas test mana pun.
class GalatSimulasiKoneksi implements Exception {
  const GalatSimulasiKoneksi();

  @override
  String toString() => 'FirebaseException ([firestore/unavailable] '
      'Simulasi koneksi gagal dari LayananMemori.)';
}

/// Pelaksana [LayananData] di memori, khusus untuk widget test.
///
/// Tanpa ini, Beranda yang membaca stream Firestore akan menghubungi jaringan
/// saat diuji dan seluruh test gagal (materi Minggu 10: "inject
/// LayananMemori()").
///
/// Aturan bisnisnya tidak ditulis ulang: [pastikanBolehDiubah] dan
/// [pastikanTidakDuplikat] dipakai bersama dengan [LayananFirestore], jadi
/// test menguji aturan yang sama dengan yang berjalan di server.
class LayananMemori implements LayananData {
  LayananMemori({
    List<Laporan>? laporanAwal,
    List<Ruang>? ruangAwal,
    this.uidAktif = 'uji-uid',
    String namaPengguna = 'Mahasiswa Uji',
    String peranAwal = peranPemohon,
    this.gagalMuat = false,
    this.gagalTulis = false,
  })  : _laporan = List<Laporan>.of(laporanAwal ?? const <Laporan>[]),
        _ruang = List<Ruang>.of(ruangAwal ?? const <Ruang>[]),
        _nama = namaPengguna,
        _peran = peranAwal;

  final List<Laporan> _laporan;
  final List<Ruang> _ruang;
  final String uidAktif;
  String _nama;
  String _peran;
  int _urut = 0;

  /// Bila benar, setiap pembacaan melempar [GalatSimulasiKoneksi].
  bool gagalMuat;

  /// Bila benar, setiap penulisan melempar [GalatSimulasiKoneksi].
  bool gagalTulis;

  /// Menyalakan atau mematikan simulasi kegagalan di tengah pengujian.
  ///
  /// Inilah yang membuat "koneksi pulih" bisa diuji: mula-mula [gagalMuat]
  /// dinyalakan untuk memunculkan keadaan galat, lalu dimatikan tepat
  /// sebelum tombol "Coba lagi" ditekan (materi Minggu 14 slide 13).
  /// Parameter yang tidak disebut dibiarkan seperti semula.
  void aturSimulasiGagal({bool? gagalMuat, bool? gagalTulis}) {
    if (gagalMuat != null) this.gagalMuat = gagalMuat;
    if (gagalTulis != null) this.gagalTulis = gagalTulis;
  }

  /// Pemicu perubahan. Tanpa ini, StreamBuilder tidak pernah menerima
  /// data baru setelah laporan ditambah atau diubah.
  final StreamController<void> _perubahan = StreamController<void>.broadcast();

  /// Pemicu terpisah untuk dokumen profil pengguna, supaya sapaan Beranda
  /// dan gerbang peran ikut berubah tanpa harus memuat ulang daftar laporan.
  ///
  /// Nama dan peran berada pada dokumen yang sama, jadi keduanya memakai
  /// satu pemicu. Memisahkannya menjadi dua hanya akan membuat satu
  /// perubahan dokumen memancarkan dua peristiwa.
  final StreamController<void> _namaPerubahan =
      StreamController<void>.broadcast();

  /// Seluruh isi penyimpanan, termasuk milik pengguna lain. Dipakai test
  /// untuk memeriksa apa yang tersimpan, bukan apa yang tampil.
  List<Laporan> get semua => List<Laporan>.unmodifiable(_laporan);

  List<Laporan> _milik(String uid) {
    final List<Laporan> hasil =
        _laporan.where((Laporan l) => l.pelaporUid == uid).toList();
    hasil.sort((Laporan a, Laporan b) {
      final DateTime waktuA = a.dibuatPada ?? a.tanggal;
      final DateTime waktuB = b.dibuatPada ?? b.tanggal;
      return waktuB.compareTo(waktuA);
    });
    return hasil;
  }

  void _pancarkan() {
    if (!_perubahan.isClosed) _perubahan.add(null);
  }

  @override
  Stream<List<Laporan>> streamLaporanSaya(String uid) async* {
    // Galat dilempar dari dalam `async*`, sehingga muncul sebagai peristiwa
    // error pada stream — persis seperti StreamBuilder Firestore yang gagal.
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    // Nilai pertama dikirim langsung supaya StreamBuilder tidak menunggu
    // tanpa alasan; sisanya mengikuti setiap perubahan.
    yield _milik(uid);
    yield* _perubahan.stream.map((_) => _milik(uid));
  }

  @override
  Stream<List<Laporan>> streamSemuaLaporan() async* {
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    yield _semuaTerurut();
    yield* _perubahan.stream.map((_) => _semuaTerurut());
  }

  List<Laporan> _semuaTerurut() {
    final List<Laporan> hasil = List<Laporan>.of(_laporan);
    hasil.sort((Laporan a, Laporan b) {
      final DateTime waktuA = a.dibuatPada ?? a.tanggal;
      final DateTime waktuB = b.dibuatPada ?? b.tanggal;
      return waktuB.compareTo(waktuA);
    });
    return hasil;
  }

  @override
  Future<void> tambahLaporan(Laporan laporan) async {
    if (gagalTulis) throw const GalatSimulasiKoneksi();

    _urut++;
    final Laporan calon = laporan.salin(
      id: 'uji-$_urut',
      pelaporUid: uidAktif,
      dibuatPada: DateTime.now(),
    );

    pastikanTidakDuplikat(semua: _laporan, calon: calon);

    _laporan.add(calon);
    _pancarkan();
  }

  @override
  Future<void> ubahLaporan({
    required String id,
    required Laporan data,
  }) async {
    if (gagalTulis) throw const GalatSimulasiKoneksi();

    final int i = _laporan.indexWhere((Laporan l) => l.id == id);
    if (i < 0) {
      throw const OperasiDitolakException('Laporan sudah tidak ada.');
    }

    final Laporan lama = _laporan[i];
    pastikanBolehDiubah(laporan: lama, uidAktif: uidAktif, aksi: 'diubah');
    pastikanTidakDuplikat(semua: _laporan, calon: data, abaikanId: id);

    // salin() hanya menimpa field yang disebut, jadi id, pelaporUid,
    // status, dan dibuatPada tetap seperti semula — sama seperti update()
    // pada Firestore.
    _laporan[i] = lama.salin(
      ruangId: data.ruangId,
      lokasi: data.lokasi,
      kategori: data.kategori,
      urgensi: data.urgensi,
      tanggal: data.tanggal,
      jumlahUnit: data.jumlahUnit,
      deskripsi: data.deskripsi,
      diubahPada: DateTime.now(),
    );
    _pancarkan();
  }

  @override
  Future<void> hapusLaporan(String id) async {
    if (gagalTulis) throw const GalatSimulasiKoneksi();

    final int i = _laporan.indexWhere((Laporan l) => l.id == id);
    if (i < 0) {
      throw const OperasiDitolakException('Laporan sudah tidak ada.');
    }

    pastikanBolehDiubah(
      laporan: _laporan[i],
      uidAktif: uidAktif,
      aksi: 'dihapus',
    );

    _laporan.removeAt(i);
    _pancarkan();
  }

  @override
  Future<List<Ruang>> ambilRuang() async {
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    if (_ruang.isEmpty) {
      _ruang.addAll(daftarRuangAwal);
    }
    return List<Ruang>.unmodifiable(_ruang);
  }

  @override
  Future<void> simpanKetersediaanRuang({
    required String idRuang,
    required bool tersedia,
  }) async {
    if (gagalTulis) throw const GalatSimulasiKoneksi();

    final int i = _ruang.indexWhere((Ruang r) => r.idRuang == idRuang);
    if (i < 0) {
      throw const OperasiDitolakException('Ruang tidak ditemukan.');
    }
    _ruang[i] = _ruang[i].salin(tersedia: tersedia);
  }

  @override
  Future<void> putuskanLaporan({
    required String id,
    required String status,
    required String catatan,
    required String olehUid,
  }) async {
    if (gagalTulis) throw const GalatSimulasiKoneksi();

    final int i = _laporan.indexWhere((Laporan l) => l.id == id);
    if (i < 0) {
      throw const OperasiDitolakException('Laporan sudah tidak ada.');
    }

    final Laporan lama = _laporan[i];
    pastikanKeputusanSah(laporan: lama, statusBaru: status, catatan: catatan);

    _laporan[i] = lama.salin(
      status: status,
      catatanAdmin: catatan.trim(),
      diubahPada: DateTime.now(),
    );
    _pancarkan();
  }

  @override
  Stream<String?> streamNamaPengguna(String uid) async* {
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    yield _nama;
    yield* _namaPerubahan.stream.map((_) => _nama);
  }

  @override
  Future<String?> ambilNamaPengguna(String uid) async {
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    final String rapi = _nama.trim();
    return rapi.isEmpty ? null : rapi;
  }

  @override
  Future<void> simpanNamaPengguna({
    required String uid,
    required String nama,
  }) async {
    _nama = nama.trim();
    if (!_namaPerubahan.isClosed) _namaPerubahan.add(null);
  }

  @override
  Stream<Pengguna?> streamPenggunaAktif(String uid) async* {
    if (gagalMuat) throw const GalatSimulasiKoneksi();

    yield _penggunaUntuk(uid);
    yield* _namaPerubahan.stream.map((_) => _penggunaUntuk(uid));
  }

  Pengguna? _penggunaUntuk(String uid) {
    // Hanya satu akun yang hidup di dalam tiruan ini. UID lain dianggap
    // belum punya dokumen profil, sama seperti Firestore yang mengembalikan
    // null untuk dokumen yang tidak ada.
    if (uid != uidAktif) return null;
    return Pengguna(uid: uid, nama: _nama, peran: _peran);
  }

  /// Mengubah peran akun tiruan di tengah pengujian.
  ///
  /// Padanan dari mengubah field `peran` di Firebase Console: satu-satunya
  /// cara yang sah untuk menjadikan seseorang admin (materi Minggu 15
  /// slide 7). Tidak ada method setara di [LayananData], karena aplikasi
  /// memang tidak boleh menaikkan peran sendiri.
  void aturPeran(String peran) {
    _peran = peran;
    if (!_namaPerubahan.isClosed) _namaPerubahan.add(null);
  }
}
