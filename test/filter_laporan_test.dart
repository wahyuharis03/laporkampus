import 'package:flutter_test/flutter_test.dart';
import 'package:laporkampus/data/data_laporan.dart';
import 'package:laporkampus/utils/filter_laporan.dart';

/// Unit test untuk fungsi penyaring.
///
/// Berkas ini sengaja tidak membangun satu widget pun. Itu keuntungan utama
/// menaruh aturan pencarian di fungsi murni: aturannya bisa diuji cepat
/// tanpa menunggu antarmuka dirender (materi Minggu 13 bagian 3).
Laporan _laporan({
  String id = 'x',
  String lokasi = 'Gedung A',
  String kategori = 'Listrik',
  String deskripsi = 'Lampu mati',
  String status = statusMenunggu,
  DateTime? tanggal,
}) {
  return Laporan(
    id: id,
    pelaporUid: 'uid',
    ruangId: 'GEDUNG-A',
    lokasi: lokasi,
    kategori: kategori,
    urgensi: 'Tinggi',
    tanggal: tanggal ?? DateTime(2026, 11, 30),
    jumlahUnit: 1,
    deskripsi: deskripsi,
    status: status,
  );
}

void main() {
  final List<Laporan> contoh = <Laporan>[
    _laporan(
      id: 'a',
      lokasi: 'Gedung A',
      kategori: 'Listrik',
      deskripsi: 'Empat lampu mati',
      status: statusMenunggu,
      tanggal: DateTime(2026, 11, 30),
    ),
    _laporan(
      id: 'b',
      lokasi: 'Perpustakaan Lantai 2',
      kategori: 'Furnitur',
      deskripsi: 'Dua kursi baca patah',
      status: statusDiproses,
      tanggal: DateTime(2026, 12, 2),
    ),
    _laporan(
      id: 'c',
      lokasi: 'Gedung G - Ruang Lab',
      kategori: 'Jaringan & Internet',
      deskripsi: 'Kabel jaringan putus',
      status: statusMenunggu,
      tanggal: DateTime(2026, 12, 4),
    ),
  ];

  List<String> idDari(List<Laporan> hasil) {
    return hasil.map((Laporan l) => l.id).toList();
  }

  group('Pencarian kata kunci', () {
    test('Kata kunci kosong mengembalikan semua laporan', () {
      expect(saringLaporan(contoh), contoh);
      expect(saringLaporan(contoh, kataKunci: '   ').length, 3);
    });

    test('Mencocokkan nama lokasi tanpa membedakan huruf besar-kecil', () {
      expect(idDari(saringLaporan(contoh, kataKunci: 'gedung a')), <String>['a']);
      expect(idDari(saringLaporan(contoh, kataKunci: 'GEDUNG A')), <String>['a']);
    });

    test('Mencocokkan kategori', () {
      expect(idDari(saringLaporan(contoh, kataKunci: 'furnitur')), <String>['b']);
    });

    test('Mencocokkan kata di dalam deskripsi', () {
      expect(idDari(saringLaporan(contoh, kataKunci: 'kursi')), <String>['b']);
    });

    test('Spasi berlebih di tepi kata kunci diabaikan', () {
      expect(
        idDari(saringLaporan(contoh, kataKunci: '   jaringan   ')),
        <String>['c'],
      );
    });

    test('Mencocokkan tanggal dalam bentuk tampilan maupun ISO', () {
      // "30 Nov 2026" seperti yang tampil di kartu.
      expect(idDari(saringLaporan(contoh, kataKunci: 'nov')), <String>['a']);
      // "2026-12-02" seperti yang tersimpan di Firestore.
      expect(idDari(saringLaporan(contoh, kataKunci: '2026-12-02')), <String>['b']);
    });

    test('Kata kunci yang tidak ada menghasilkan daftar kosong', () {
      expect(saringLaporan(contoh, kataKunci: 'kolam renang'), isEmpty);
    });
  });

  group('Filter status', () {
    test('Status Semua tidak menyaring apa pun', () {
      expect(saringLaporan(contoh, status: semuaStatus).length, 3);
    });

    test('Hanya status yang dipilih yang tampil', () {
      expect(
        idDari(saringLaporan(contoh, status: statusMenunggu)),
        <String>['a', 'c'],
      );
      expect(idDari(saringLaporan(contoh, status: statusSelesai)), isEmpty);
    });

    test('Kata kunci dan status harus cocok keduanya', () {
      // "gedung" ada di a dan c, tetapi hanya a yang berstatus Menunggu
      // bila statusnya Menunggu dan kata kuncinya "lampu".
      expect(
        idDari(saringLaporan(
          contoh,
          kataKunci: 'gedung',
          status: statusMenunggu,
        )),
        <String>['a', 'c'],
      );
      expect(
        idDari(saringLaporan(
          contoh,
          kataKunci: 'kabel',
          status: statusMenunggu,
        )),
        <String>['c'],
      );
      expect(
        saringLaporan(contoh, kataKunci: 'kabel', status: statusSelesai),
        isEmpty,
      );
    });
  });

  group('Jumlah per status', () {
    test('Dihitung dari daftar lengkap, bukan hasil saringan', () {
      final Map<String, int> jumlah = hitungStatus(contoh);

      expect(jumlah[kunciTotal], 3);
      expect(jumlah[statusMenunggu], 2);
      expect(jumlah[statusDiproses], 1);
      expect(jumlah[statusSelesai], 0);
    });

    test('Angka tidak berubah walaupun daftar sedang disaring', () {
      final List<Laporan> tersaring =
          saringLaporan(contoh, kataKunci: 'kabel');
      final Map<String, int> jumlah = hitungStatus(contoh);

      expect(tersaring.length, 1);
      expect(jumlah[kunciTotal], 3);
      expect(jumlah[statusMenunggu], 2);
    });

    test('Daftar kosong menghasilkan semua angka nol', () {
      final Map<String, int> jumlah = hitungStatus(const <Laporan>[]);

      expect(jumlah[kunciTotal], 0);
      expect(jumlah[statusMenunggu], 0);
    });

    test('Status kosong pada dokumen lama dihitung sebagai Menunggu', () {
      final Map<String, int> jumlah = hitungStatus(<Laporan>[
        _laporan(id: 'lama', status: ''),
      ]);

      expect(jumlah[statusMenunggu], 1);
      expect(jumlah[kunciTotal], 1);
    });
  });

  group('Penanda filter aktif', () {
    test('Salah bila kata kunci kosong dan status Semua', () {
      expect(filterAktif(), isFalse);
      expect(filterAktif(kataKunci: '  ', status: semuaStatus), isFalse);
    });

    test('Benar bila ada kata kunci atau status dipilih', () {
      expect(filterAktif(kataKunci: 'lampu'), isTrue);
      expect(filterAktif(status: statusSelesai), isTrue);
    });
  });
}
