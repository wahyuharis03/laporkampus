// Unit test metrik bisnis dan aturan keputusan pengelola.
//
// Keduanya fungsi murni, jadi diuji tanpa membangun antarmuka. Materi
// Minggu 15 slide 9 menyebut alasan memisahkan metrik ke berkas utilitas:
// supaya bisa di-unit-test. Berkas ini adalah bukti alasan itu.

import 'package:flutter_test/flutter_test.dart';

import 'package:laporkampus/data/data_laporan.dart';
import 'package:laporkampus/domain/aturan_keputusan.dart';
import 'package:laporkampus/domain/aturan_laporan.dart';
import 'package:laporkampus/utils/metrik_bisnis.dart';

Laporan buat({
  String status = statusMenunggu,
  String lokasi = 'Gedung A',
  int jumlahUnit = 2,
  String catatan = '',
}) {
  return Laporan(
    id: 'l-$status-$lokasi-$jumlahUnit',
    pelaporUid: 'uji-uid',
    ruangId: 'GEDUNG-A',
    lokasi: lokasi,
    kategori: 'Listrik',
    urgensi: 'Tinggi',
    tanggal: DateTime(2026, 12, 14),
    jumlahUnit: jumlahUnit,
    deskripsi: 'Lampu mati.',
    status: status,
    catatanAdmin: catatan,
  );
}

Ruang ruang(String id, {bool tersedia = true}) {
  return Ruang(
    idRuang: id,
    namaRuang: 'Ruang $id',
    gedung: 'Gedung',
    lantai: '',
    tersedia: tersedia,
  );
}

void main() {
  group('Metrik bisnis', () {
    test('Menghitung jumlah per status dan total', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[
          buat(status: statusMenunggu),
          buat(status: statusMenunggu),
          buat(status: statusDiproses),
          buat(status: statusSelesai),
          buat(status: statusDitolak),
        ],
        ruang: <Ruang>[],
      );

      expect(m.totalPengajuan, 5);
      expect(m.menunggu, 2);
      expect(m.diproses, 1);
      expect(m.selesai, 1);
      expect(m.ditolak, 1);
    });

    test('Tingkat persetujuan hanya menghitung laporan yang diputuskan', () {
      // 3 diputuskan: 2 disetujui (Diproses + Selesai), 1 ditolak → 66,7%.
      // Dua laporan yang masih Menunggu tidak boleh menurunkan angka ini.
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[
          buat(status: statusMenunggu),
          buat(status: statusMenunggu),
          buat(status: statusDiproses),
          buat(status: statusSelesai),
          buat(status: statusDitolak),
        ],
        ruang: <Ruang>[],
      );

      expect(m.tingkatPersetujuan, 66.7);
      expect(m.belumAdaKeputusan, isFalse);
    });

    test('Belum ada keputusan dibedakan dari persetujuan nol persen', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[buat(), buat()],
        ruang: <Ruang>[],
      );

      // Angkanya sama-sama nol, tetapi artinya berbeda: layar harus
      // menampilkan tanda pisah, bukan "0%".
      expect(m.tingkatPersetujuan, 0);
      expect(m.belumAdaKeputusan, isTrue);
    });

    test('Semua ditolak menghasilkan nol persen, bukan belum ada keputusan',
        () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[
          buat(status: statusDitolak),
          buat(status: statusDitolak),
        ],
        ruang: <Ruang>[],
      );

      expect(m.tingkatPersetujuan, 0);
      expect(m.belumAdaKeputusan, isFalse);
    });

    test('Unit terlayani menjumlah unit pada laporan yang disetujui', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[
          buat(status: statusDiproses, jumlahUnit: 3),
          buat(status: statusSelesai, jumlahUnit: 4),
          // Ditolak dan Menunggu tidak dihitung: belum ada pekerjaan.
          buat(status: statusDitolak, jumlahUnit: 10),
          buat(status: statusMenunggu, jumlahUnit: 10),
        ],
        ruang: <Ruang>[],
      );

      expect(m.unitTerlayani, 7);
    });

    test('Utilisasi diurutkan menurun lalu A-Z saat jumlahnya sama', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[
          buat(lokasi: 'Gedung B'),
          buat(lokasi: 'Gedung A'),
          buat(lokasi: 'Gedung B'),
          buat(lokasi: 'Perpustakaan'),
        ],
        ruang: <Ruang>[],
      );

      expect(m.utilisasiPerRuang.length, 3);
      expect(m.utilisasiPerRuang.first.nama, 'Gedung B');
      expect(m.utilisasiPerRuang.first.jumlah, 2);
      // Dua sisanya sama-sama satu, jadi urutannya alfabetis dan pasti.
      expect(m.utilisasiPerRuang[1].nama, 'Gedung A');
      expect(m.utilisasiPerRuang[2].nama, 'Perpustakaan');
    });

    test('Lokasi kosong tidak dibuatkan baris utilisasi', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[buat(lokasi: '   '), buat(lokasi: 'Gedung A')],
        ruang: <Ruang>[],
      );

      expect(m.utilisasiPerRuang.length, 1);
      expect(m.utilisasiPerRuang.single.nama, 'Gedung A');
    });

    test('Status tak dikenal dihitung sebagai menunggu', () {
      // Salah ketik di Console tidak boleh membuat laporan hilang dari
      // antrean: laporan itu tetap butuh keputusan.
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: <Laporan>[buat(status: 'Menuggu')],
        ruang: <Ruang>[],
      );

      expect(m.menunggu, 1);
      expect(m.totalPengajuan, 1);
    });

    test('Kesehatan aset menghitung ruang tersedia dan diperbaiki', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: const <Laporan>[],
        ruang: <Ruang>[
          ruang('A'),
          ruang('B'),
          ruang('C', tersedia: false),
        ],
      );

      expect(m.ruangTersedia, 2);
      expect(m.ruangPerbaikan, 1);
    });

    test('Daftar kosong tidak menghasilkan pembagian nol', () {
      final MetrikBisnis m = hitungMetrikBisnis(
        laporan: const <Laporan>[],
        ruang: const <Ruang>[],
      );

      expect(m.totalPengajuan, 0);
      expect(m.tingkatPersetujuan, 0);
      expect(m.utilisasiPerRuang, isEmpty);
      expect(m.belumAdaKeputusan, isTrue);
    });
  });

  group('Aturan keputusan pengelola', () {
    test('Menunggu boleh diproses, diselesaikan, atau ditolak', () {
      for (final String status in statusKeputusan) {
        expect(
          () => pastikanKeputusanSah(
            laporan: buat(),
            statusBaru: status,
            catatan: 'Alasan yang cukup panjang',
          ),
          returnsNormally,
        );
      }
    });

    test('Diproses boleh diselesaikan', () {
      expect(
        () => pastikanKeputusanSah(
          laporan: buat(status: statusDiproses),
          statusBaru: statusSelesai,
          catatan: '',
        ),
        returnsNormally,
      );
    });

    test('Laporan yang sudah final tidak dapat diputuskan lagi', () {
      for (final String status in <String>[statusSelesai, statusDitolak]) {
        expect(
          () => pastikanKeputusanSah(
            laporan: buat(status: status),
            statusBaru: statusDiproses,
            catatan: '',
          ),
          throwsA(isA<OperasiDitolakException>()),
        );
      }
    });

    test('Penolakan tanpa alasan yang cukup ditolak', () {
      // Empat karakter: satu di bawah ambang.
      expect(
        () => pastikanKeputusanSah(
          laporan: buat(),
          statusBaru: statusDitolak,
          catatan: 'abc ',
        ),
        throwsA(isA<OperasiDitolakException>()),
      );

      // Lima karakter: batas terendah yang diterima.
      expect(
        () => pastikanKeputusanSah(
          laporan: buat(),
          statusBaru: statusDitolak,
          catatan: 'abcde',
        ),
        returnsNormally,
      );
    });

    test('Status di luar daftar keputusan ditolak', () {
      expect(
        () => pastikanKeputusanSah(
          laporan: buat(),
          statusBaru: statusMenunggu,
          catatan: '',
        ),
        throwsA(isA<OperasiDitolakException>()),
      );
    });

    test('Memutuskan ke status yang sama ditolak', () {
      expect(
        () => pastikanKeputusanSah(
          laporan: buat(status: statusDiproses),
          statusBaru: statusDiproses,
          catatan: '',
        ),
        throwsA(isA<OperasiDitolakException>()),
      );
    });
  });
}
