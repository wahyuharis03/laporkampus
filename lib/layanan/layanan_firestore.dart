import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/data_laporan.dart';
import '../domain/aturan_laporan.dart';
import 'layanan_data.dart';

/// Pelaksana [LayananData] di atas Cloud Firestore.
///
/// Nama koleksi: `users` (profil), `ruang` (data master), `laporan`
/// (transaksi). Susunan tiga lapis ini mengikuti rancangan di proposal UTS
/// bagian 8.
class LayananFirestore implements LayananData {
  const LayananFirestore();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _laporanRef =>
      _db.collection('laporan');

  CollectionReference<Map<String, dynamic>> get _ruangRef =>
      _db.collection('ruang');

  String _uidWajib() {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const OperasiDitolakException('Pengguna belum masuk.');
    }
    return user.uid;
  }

  @override
  Stream<List<Laporan>> streamLaporanSaya(String uid) {
    // Hanya `where`, tanpa `orderBy`. Menggabungkan where dan orderBy pada
    // kolom berbeda menuntut indeks komposit yang butuh beberapa menit
    // dibuat; pengurutan dilakukan di Dart supaya layar langsung tampil
    // (materi Minggu 10).
    return _laporanRef.where('pelaporUid', isEqualTo: uid).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        final List<Laporan> hasil = snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                Laporan.dariPeta(d.id, d.data()))
            .toList();
        hasil.sort((Laporan a, Laporan b) {
          final DateTime waktuA = a.dibuatPada ?? a.tanggal;
          final DateTime waktuB = b.dibuatPada ?? b.tanggal;
          return waktuB.compareTo(waktuA);
        });
        return hasil;
      },
    );
  }

  @override
  Future<void> tambahLaporan(Laporan laporan) async {
    final String uid = _uidWajib();
    final Laporan calon = laporan.salin(pelaporUid: uid);

    await _pastikanTidakDuplikat(calon);

    await _laporanRef.add(<String, dynamic>{
      ...calon.kePetaBaru(),
      'dibuatPada': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> ubahLaporan({
    required String id,
    required Laporan data,
  }) async {
    final String uid = _uidWajib();
    final DocumentReference<Map<String, dynamic>> ref = _laporanRef.doc(id);
    final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();

    if (!snap.exists) {
      throw const OperasiDitolakException(
        'Laporan sudah tidak ada. Mungkin dihapus dari perangkat lain.',
      );
    }

    final Laporan lama = Laporan.dariPeta(snap.id, snap.data()!);
    pastikanBolehDiubah(laporan: lama, uidAktif: uid, aksi: 'diubah');
    await _pastikanTidakDuplikat(data, abaikanId: id);

    // update(), bukan set(). set() menimpa dokumen utuh sehingga
    // dibuatPada, pelaporUid, dan status hilang (materi Minggu 11 slide 8).
    await ref.update(<String, dynamic>{
      ...data.kePetaPerubahan(),
      'diubahPada': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> hapusLaporan(String id) async {
    final String uid = _uidWajib();
    final DocumentReference<Map<String, dynamic>> ref = _laporanRef.doc(id);
    final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();

    if (!snap.exists) {
      throw const OperasiDitolakException('Laporan sudah tidak ada.');
    }

    final Laporan lama = Laporan.dariPeta(snap.id, snap.data()!);
    pastikanBolehDiubah(laporan: lama, uidAktif: uid, aksi: 'dihapus');

    await ref.delete();
  }

  Future<void> _pastikanTidakDuplikat(
    Laporan calon, {
    String? abaikanId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _laporanRef
        .where('tanggal', isEqualTo: tanggalIso(calon.tanggal))
        .get();

    final List<Laporan> semua = snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            Laporan.dariPeta(d.id, d.data()))
        .toList();

    pastikanTidakDuplikat(
      semua: semua,
      calon: calon,
      abaikanId: abaikanId,
    );
  }

  @override
  Future<List<Ruang>> ambilRuang() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _ruangRef.get();
    if (snap.docs.isEmpty) {
      await _seedRuang();
      return List<Ruang>.of(daftarRuangAwal);
    }

    final List<Ruang> hasil = snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            Ruang.dariPeta(d.id, d.data()))
        .toList();
    hasil.sort((Ruang a, Ruang b) => a.namaRuang.compareTo(b.namaRuang));
    return hasil;
  }

  /// Mengisi koleksi `ruang` sekali saja.
  ///
  /// Ditulis dengan satu WriteBatch supaya enam dokumen masuk bersama;
  /// kalau gagal di tengah, tidak ada koleksi setengah jadi.
  Future<void> _seedRuang() async {
    final WriteBatch batch = _db.batch();
    for (final Ruang ruang in daftarRuangAwal) {
      batch.set(_ruangRef.doc(ruang.idRuang), ruang.kePeta());
    }
    await batch.commit();
  }

  @override
  Stream<String?> streamNamaPengguna(String uid) {
    return _db.collection('users').doc(uid).snapshots().map(
      (DocumentSnapshot<Map<String, dynamic>> snap) {
        final String? nama = snap.data()?['nama'] as String?;
        if (nama == null || nama.trim().isEmpty) return null;
        return nama.trim();
      },
    );
  }

  @override
  Future<String?> ambilNamaPengguna(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snap =
        await _db.collection('users').doc(uid).get();
    final String? nama = snap.data()?['nama'] as String?;
    if (nama == null || nama.trim().isEmpty) return null;
    return nama.trim();
  }

  @override
  Future<void> simpanNamaPengguna({
    required String uid,
    required String nama,
  }) async {
    // merge: true supaya field lain pada dokumen yang sama tidak terhapus.
    await _db.collection('users').doc(uid).set(
      <String, dynamic>{
        'nama': nama.trim(),
        'diperbaruiPada': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
