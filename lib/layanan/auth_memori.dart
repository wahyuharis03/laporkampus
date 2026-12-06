import 'dart:async';

import 'auth_layanan.dart';

/// Pelaksana [AuthLayanan] di memori, untuk widget test dan pratinjau.
///
/// Sebelumnya alur masuk dan keluar tidak bisa diuji sama sekali, karena
/// `AuthLayanan` lama memanggil `FirebaseAuth.instance` langsung. Kelas ini
/// menutup celah itu: pengujian bisa memulai dalam keadaan sudah masuk,
/// memeriksa bahwa tombol Keluar benar-benar mengosongkan sesi, dan
/// memunculkan kegagalan login tanpa jaringan.
///
/// Perilakunya sengaja meniru Firebase pada dua hal yang paling mudah salah:
/// pesan kredensial salah **tidak** membedakan "email belum terdaftar" dari
/// "password salah" (mencegah penebakan email), dan mendaftar dengan
/// identitas yang sudah ada ditolak.
class AuthMemori implements AuthLayanan {
  AuthMemori({
    PenggunaAuth? penggunaAwal,
    Map<String, String>? akun,
  })  : _pengguna = penggunaAwal,
        _akun = <String, String>{
          // Kunci dinormalkan lebih dulu, supaya akun yang didaftarkan
          // dengan NIM tetap bisa dipakai masuk memakai email, persis
          // seperti Firebase (lihat emailDariIdentitas).
          for (final MapEntry<String, String> e
              in (akun ?? const <String, String>{}).entries)
            emailDariIdentitas(e.key): e.value,
        };

  PenggunaAuth? _pengguna;

  /// Peta email (hasil [emailDariIdentitas]) ke password.
  final Map<String, String> _akun;

  final StreamController<PenggunaAuth?> _perubahan =
      StreamController<PenggunaAuth?>.broadcast();

  /// Jumlah percobaan masuk, termasuk yang gagal. Dipakai pengujian untuk
  /// memastikan tombol yang ditekan benar-benar memanggil layanan.
  int percobaanMasuk = 0;

  /// Bila diisi, setiap percobaan masuk gagal dengan galat ini. Dipakai
  /// untuk menguji tampilan pesan kesalahan tanpa membuat akun sungguhan.
  GalatAuth? galatMasuk;

  @override
  PenggunaAuth? get penggunaAktif => _pengguna;

  @override
  Stream<PenggunaAuth?> get statusLogin async* {
    // Nilai pertama dikirim sendiri, bukan menunggu perubahan. Tanpa itu
    // StreamBuilder di CekStatusLogin berputar selamanya pada pengujian,
    // karena controller broadcast tidak menyimpan nilai terakhir.
    yield _pengguna;
    yield* _perubahan.stream;
  }

  @override
  Future<void> masuk({
    required String identitas,
    required String password,
  }) async {
    percobaanMasuk++;
    if (galatMasuk != null) throw galatMasuk!;

    final String email = emailDariIdentitas(identitas);
    final String? tersimpan = _akun[email];
    if (tersimpan == null || tersimpan != password) {
      // Satu pesan untuk dua sebab, sama seperti Firebase.
      throw const GalatAuth('invalid-credential');
    }

    _pasang(_penggunaUntuk(email));
  }

  @override
  Future<void> daftar({
    required String identitas,
    required String password,
  }) async {
    final String email = emailDariIdentitas(identitas);
    if (_akun.containsKey(email)) {
      throw const GalatAuth('email-already-in-use');
    }

    _akun[email] = password;
    _pasang(_penggunaUntuk(email));
  }

  @override
  Future<void> keluar() async {
    _pasang(null);
  }

  /// Menaruh pengguna baru lalu memberi tahu pendengar stream.
  void _pasang(PenggunaAuth? pengguna) {
    _pengguna = pengguna;
    if (!_perubahan.isClosed) _perubahan.add(pengguna);
  }

  /// UID tiruan memakai email hasil normalisasi.
  ///
  /// Firebase memakai UID acak, tetapi di pengujian yang dibutuhkan hanya
  /// nilai yang tetap dan unik untuk menyaring dokumen. Memakai email
  /// membuat nilai itu mudah dibaca saat pengujian gagal.
  PenggunaAuth _penggunaUntuk(String email) {
    return PenggunaAuth(uid: email, namaTampilan: null, email: email);
  }

  /// Menutup stream. Dipanggil pengujian pada `addTearDown`.
  Future<void> tutup() => _perubahan.close();
}
