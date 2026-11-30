import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/data_laporan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';

/// Halaman Form Laporan (H3 pada sitemap Minggu 3).
///
/// Sejak Minggu 11 halaman ini punya dua mode, dan itulah inti materi:
/// [laporanAwal] null berarti mode tambah, berisi berarti mode ubah.
/// Validasi, pemilihan ruang, dan pemilih tanggal tidak ditulis ulang —
/// hanya tujuan simpannya yang berbeda (materi Minggu 11 slide 15).
class FormLaporanPage extends StatefulWidget {
  const FormLaporanPage({super.key, this.laporanAwal, required this.uid});

  /// Data lama saat mengubah. Null berarti menambah laporan baru.
  final Laporan? laporanAwal;

  /// UID pemilik laporan yang sedang dibuat atau diubah.
  final String uid;

  @override
  State<FormLaporanPage> createState() => _FormLaporanPageState();
}

class _FormLaporanPageState extends State<FormLaporanPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _tanggalController = TextEditingController();
  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  String? _ruangId;
  String? _kategori;
  String? _urgensi;
  DateTime? _tanggal;

  List<Ruang> _ruang = <Ruang>[];
  bool _memuatRuang = true;
  String? _galatRuang;
  bool _sedangSimpan = false;

  bool get _modeUbah => widget.laporanAwal != null;

  @override
  void initState() {
    super.initState();

    final Laporan? awal = widget.laporanAwal;
    if (awal != null) {
      _ruangId = awal.ruangId;
      _kategori = awal.kategori;
      _urgensi = awal.urgensi;
      _tanggal = awal.tanggal;
      _tanggalController.text = formatTanggal(awal.tanggal);
      _jumlahController.text = awal.jumlahUnit.toString();
      _deskripsiController.text = awal.deskripsi;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ruang.isEmpty && _galatRuang == null && _memuatRuang) {
      _muatRuang();
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _jumlahController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _muatRuang() async {
    // Jejak sementara untuk mencari sebab layar berputar. Muncul di Console
    // browser saat flutter run; hapus setelah masalahnya ketemu.
    debugPrint('[ruang] mulai memuat');
    try {
      // LingkupData.of ikut di dalam try. Kalau ia melempar (mis. halaman
      // dibuka di luar lingkup), kegagalannya berubah menjadi pesan, bukan
      // spinner yang tidak pernah berhenti.
      final LayananData layanan = LingkupData.of(context).layanan;

      // Batas waktu. Tanpa ini, sambungan Firestore yang tertahan membuat
      // Future-nya menggantung selamanya: layar berputar dan tidak ada satu
      // pun keterangan yang bisa dipakai untuk mencari sebabnya.
      List<Ruang> hasil = await layanan
          .ambilRuang()
          .timeout(const Duration(seconds: 15));
      debugPrint('[ruang] selesai: ${hasil.length} ruang');
      if (!mounted) return;

      // Ruang lama bisa saja sudah tidak ada di master data. Kalau
      // dibiarkan, dropdown akan gagal karena nilainya tidak ada di daftar.
      if (_ruangId != null &&
          !hasil.any((Ruang r) => r.idRuang == _ruangId)) {
        hasil = <Ruang>[
          ...hasil,
          Ruang(
            idRuang: _ruangId!,
            namaRuang: widget.laporanAwal?.lokasi ?? _ruangId!,
            gedung: '',
            lantai: '',
          ),
        ];
      }

      setState(() {
        _ruang = hasil;
        _memuatRuang = false;
      });
    } on TimeoutException {
      debugPrint('[ruang] timeout 15 detik');
      if (!mounted) return;
      setState(() {
        _galatRuang = 'Firestore tidak menjawab dalam 15 detik. Pastikan '
            'database Firestore sudah dibuat di Firebase Console, periksa '
            'koneksi, lalu tekan Coba lagi.';
        _memuatRuang = false;
      });
    } catch (e) {
      debugPrint('[ruang] galat: $e');
      if (!mounted) return;
      setState(() {
        _galatRuang = pesanDariGalat(e);
        _memuatRuang = false;
      });
    }
  }

  // ---------- Aturan validasi per kolom ----------

  String? _validasiRuang(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Ruang wajib dipilih';
    return null;
  }

  String? _validasiKategori(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Kategori wajib dipilih';
    return null;
  }

  String? _validasiUrgensi(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Tingkat urgensi wajib dipilih';
    return null;
  }

  String? _validasiTanggal(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Tanggal wajib diisi';
    return null;
  }

  String? _validasiJumlah(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Jumlah unit wajib diisi';
    final int? jumlah = int.tryParse(nilai);
    if (jumlah == null) return 'Harus berupa angka';
    if (jumlah <= 0) return 'Jumlah unit tidak boleh nol';
    if (jumlah > 50) return 'Maksimal 50 unit per laporan';
    return null;
  }

  String? _validasiDeskripsi(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return 'Deskripsi wajib diisi';
    if (teks.length < 15) return 'Deskripsi minimal 15 karakter';
    return null;
  }

  // ---------- Aksi ----------

  Future<void> _pilihTanggal() async {
    final DateTime hariIni = DateTime.now();
    final DateTime palingAwal = hariIni.subtract(const Duration(days: 30));

    // initialDate harus berada di dalam rentang, kalau tidak showDatePicker
    // melempar assertion. Laporan lama bisa saja lebih tua dari 30 hari.
    DateTime awal = _tanggal ?? hariIni;
    if (awal.isBefore(palingAwal)) awal = palingAwal;
    if (awal.isAfter(hariIni)) awal = hariIni;

    final DateTime? dipilih = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: palingAwal,
      lastDate: hariIni,
      helpText: 'Pilih tanggal kejadian',
    );

    if (dipilih == null) return;
    setState(() {
      _tanggal = dipilih;
      _tanggalController.text = formatTanggal(dipilih);
    });
  }

  Future<void> _kirim() async {
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final LingkupData lingkup = LingkupData.of(context);
    pesan.hideCurrentSnackBar();

    if (!(_formKey.currentState?.validate() ?? false)) {
      pesan.showSnackBar(
        const SnackBar(
          content: Text('Periksa kembali kolom yang ditandai merah.'),
          backgroundColor: warnaGalat,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final Ruang ruang = _ruang.firstWhere(
      (Ruang r) => r.idRuang == _ruangId,
    );

    final Laporan data = Laporan(
      pelaporUid: widget.uid,
      ruangId: ruang.idRuang,
      lokasi: ruang.namaRuang,
      kategori: _kategori!,
      urgensi: _urgensi!,
      tanggal: _tanggal!,
      jumlahUnit: int.parse(_jumlahController.text),
      deskripsi: _deskripsiController.text.trim(),
      status: widget.laporanAwal?.status ?? statusMenunggu,
    );

    setState(() => _sedangSimpan = true);
    try {
      if (_modeUbah) {
        await lingkup.layanan.ubahLaporan(
          id: widget.laporanAwal!.id,
          data: data,
        );
      } else {
        await lingkup.layanan.tambahLaporan(data);
      }

      pesan.showSnackBar(
        SnackBar(
          content: Text(
            _modeUbah
                ? 'Perubahan pada ${ruang.namaRuang} disimpan.'
                : 'Laporan untuk ${ruang.namaRuang} berhasil dikirim.',
          ),
          backgroundColor: warnaBerhasil,
          behavior: SnackBarBehavior.floating,
        ),
      );
      navigator.pop(true);
    } catch (e) {
      if (!mounted) return;
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangSimpan = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeUbah ? 'Ubah Laporan' : 'Form Laporan'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Text(
                  _modeUbah
                      ? 'Perbaiki data laporan'
                      : 'Isi data kerusakan fasilitas',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: teksUtama,
                  ),
                ),
                const SizedBox(height: jarakKecil),
                Text(
                  _modeUbah
                      ? 'Perubahan hanya menyentuh kolom yang Anda isi. '
                          'Status dan waktu pembuatan tetap seperti semula.'
                      : 'Kolom bertanda wajib harus diisi. Laporan yang masuk '
                          'akan berstatus Menunggu sampai ditangani tim Sarpras.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: teksSekunder,
                  ),
                ),
                const SizedBox(height: jarakBesar),
                _bangunPilihanRuang(),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori kerusakan *',
                  ),
                  hint: const Text('Pilih kategori'),
                  initialValue: _kategori,
                  items: <DropdownMenuItem<String>>[
                    for (final String kategori in daftarKategori)
                      DropdownMenuItem<String>(
                        value: kategori,
                        child: Text(kategori),
                      ),
                  ],
                  onChanged: (String? nilai) {
                    setState(() => _kategori = nilai);
                  },
                  validator: _validasiKategori,
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tingkat urgensi *',
                  ),
                  hint: const Text('Pilih tingkat urgensi'),
                  initialValue: _urgensi,
                  items: <DropdownMenuItem<String>>[
                    for (final String urgensi in daftarUrgensi)
                      DropdownMenuItem<String>(
                        value: urgensi,
                        child: Text(urgensi),
                      ),
                  ],
                  onChanged: (String? nilai) {
                    setState(() => _urgensi = nilai);
                  },
                  validator: _validasiUrgensi,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _tanggalController,
                  readOnly: true,
                  onTap: _pilihTanggal,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal kejadian *',
                    hintText: 'Pilih tanggal',
                    suffixIcon: Icon(Icons.event_outlined),
                  ),
                  validator: _validasiTanggal,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _jumlahController,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Jumlah unit rusak *',
                    hintText: 'Contoh: 2',
                    helperText: 'Angka 1 sampai 50',
                  ),
                  validator: _validasiJumlah,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _deskripsiController,
                  maxLines: 4,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi kerusakan *',
                    hintText: 'Jelaskan kondisi kerusakan secara singkat',
                    alignLabelWithHint: true,
                  ),
                  validator: _validasiDeskripsi,
                ),
                const SizedBox(height: jarakKecil),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _sedangSimpan ? null : _kirim,
                    icon: _sedangSimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _modeUbah
                                ? Icons.save_outlined
                                : Icons.send_outlined,
                          ),
                    label: Text(
                      _modeUbah ? 'Simpan Perubahan' : 'Kirim Laporan',
                    ),
                  ),
                ),
                const SizedBox(height: jarakKecil),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: maroon,
                      side: const BorderSide(color: maroon),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(height: jarakBesar),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Dropdown ruang, atau keterangan bila daftar ruang belum siap.
  Widget _bangunPilihanRuang() {
    if (_memuatRuang) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: jarakSedang),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: maroon),
            ),
            SizedBox(width: jarakKecil),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Memuat daftar ruang...',
                    style: TextStyle(fontSize: 13, color: teksSekunder),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Menunggu Firestore, paling lama 15 detik.',
                    style: TextStyle(fontSize: 12, color: teksSekunder),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_galatRuang != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(jarakSedang),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Daftar ruang gagal dimuat',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: teksUtama,
                ),
              ),
              const SizedBox(height: jarakKecil),
              Text(
                _galatRuang!,
                style: const TextStyle(fontSize: 13, color: teksSekunder),
              ),
              const SizedBox(height: jarakKecil),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _galatRuang = null;
                    _memuatRuang = true;
                  });
                  _muatRuang();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
                style: OutlinedButton.styleFrom(foregroundColor: maroon),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Ruang / lokasi fasilitas *',
      ),
      hint: const Text('Pilih ruang'),
      initialValue: _ruangId,
      items: <DropdownMenuItem<String>>[
        for (final Ruang ruang in _ruang)
          DropdownMenuItem<String>(
            value: ruang.idRuang,
            child: Text(
              ruang.namaRuang,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (String? nilai) {
        setState(() => _ruangId = nilai);
      },
      validator: _validasiRuang,
    );
  }
}
