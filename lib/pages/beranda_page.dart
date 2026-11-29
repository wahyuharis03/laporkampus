import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../layanan/auth_layanan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/label_status.dart';
import 'detail_laporan_page.dart';
import 'form_laporan_page.dart';

/// Halaman Beranda (H2 pada sitemap Minggu 3).
///
/// Sejak Minggu 10 halaman ini tidak lagi menyimpan daftar sendiri. Ia
/// membaca stream Firestore, sehingga setiap perubahan dokumen langsung
/// terlihat tanpa memuat ulang halaman (materi Minggu 10 slide 17).
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.uid});

  final String uid;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  Stream<List<Laporan>>? _stream;
  Stream<String?>? _nama;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;

    // Stream dibuat sekali, bukan di dalam build. Kalau dibuat di build,
    // setiap kali halaman digambar ulang langganan Firestore ikut dibuat
    // ulang dan daftar berkedip.
    final LayananData layanan = LingkupData.of(context).layanan;
    _stream = layanan.streamLaporanSaya(widget.uid);
    _nama = layanan.streamNamaPengguna(widget.uid);
  }

  void _muatUlang() {
    final LayananData layanan = LingkupData.of(context).layanan;
    setState(() {
      _stream = layanan.streamLaporanSaya(widget.uid);
    });
  }

  Future<void> _bukaFormLaporan() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (BuildContext context) {
        return FormLaporanPage(uid: widget.uid);
      }),
    );
  }

  void _bukaDetail(Laporan laporan) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            DetailLaporanPage(laporan: laporan, uid: widget.uid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: <Widget>[
          // Keluar memicu authStateChanges(), lalu CekStatusLogin
          // mengembalikan pengguna ke halaman masuk.
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthLayanan.keluar(),
          ),
          const Padding(
            padding: EdgeInsets.only(right: jarakSedang),
            child: CircleAvatar(
              backgroundColor: latarHalaman,
              child: Icon(Icons.person, color: maroon),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Laporan>>(
        stream: _stream,
        builder: (
          BuildContext context,
          AsyncSnapshot<List<Laporan>> snapshot,
        ) {
          final List<Laporan> data = snapshot.data ?? const <Laporan>[];
          final List<Laporan> terbaru =
              data.take(3).toList(growable: false);
          final bool memuat =
              snapshot.connectionState == ConnectionState.waiting;
          final Object? galat = snapshot.error;

          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    StreamBuilder<String?>(
                      stream: _nama,
                      builder: (
                        BuildContext context,
                        AsyncSnapshot<String?> nama,
                      ) {
                        return _Sapuan(
                          nama: nama.data,
                          onBuatLaporan: _bukaFormLaporan,
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (galat != null)
                            _KotakGalat(
                              pesan: pesanDariGalat(galat),
                              onCobaLagi: _muatUlang,
                            )
                          else ...<Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: _KartuRingkasan(
                                    label: 'Total',
                                    nilai: hitungLaporan(data),
                                    warna: teksUtama,
                                  ),
                                ),
                                const SizedBox(width: jarakKecil),
                                Expanded(
                                  child: _KartuRingkasan(
                                    label: 'Menunggu',
                                    nilai: hitungLaporan(
                                      data,
                                      status: statusMenunggu,
                                    ),
                                    warna: warnaMenunggu,
                                  ),
                                ),
                                const SizedBox(width: jarakKecil),
                                Expanded(
                                  child: _KartuRingkasan(
                                    label: 'Selesai',
                                    nilai: hitungLaporan(
                                      data,
                                      status: statusSelesai,
                                    ),
                                    warna: warnaBerhasil,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: jarakBesar),
                            const Text(
                              'Laporan Terbaru',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: teksUtama,
                              ),
                            ),
                            const SizedBox(height: jarakSedang),
                            if (memuat)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: jarakBesar,
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: maroon,
                                  ),
                                ),
                              )
                            else if (terbaru.isEmpty)
                              const SizedBox(
                                height: 240,
                                child: KeadaanKosong(
                                  ikon: Icons.inbox_outlined,
                                  pesan: 'Belum ada laporan',
                                  petunjuk: 'Tekan tombol Buat Laporan untuk '
                                      'mengirim laporan pertama Anda.',
                                ),
                              )
                            else
                              for (final Laporan laporan in terbaru)
                                ...<Widget>[
                                  _KartuLaporan(
                                    laporan: laporan,
                                    onTap: () => _bukaDetail(laporan),
                                  ),
                                  const SizedBox(height: jarakKecil),
                                ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _KotakGalat extends StatelessWidget {
  const _KotakGalat({required this.pesan, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(jarakSedang),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.cloud_off_outlined, color: warnaGalat, size: 20),
                SizedBox(width: jarakKecil),
                Expanded(
                  child: Text(
                    'Gagal memuat laporan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: teksUtama,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: jarakKecil),
            Text(
              pesan,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: teksSekunder,
              ),
            ),
            const SizedBox(height: jarakKecil),
            OutlinedButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
              style: OutlinedButton.styleFrom(foregroundColor: maroon),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sapuan extends StatelessWidget {
  const _Sapuan({required this.nama, required this.onBuatLaporan});

  final String? nama;
  final VoidCallback onBuatLaporan;

  @override
  Widget build(BuildContext context) {
    final String sapaan = (nama == null || nama!.isEmpty)
        ? 'Selamat Datang!'
        : 'Halo, $nama';

    return Container(
      padding: const EdgeInsets.all(jarakBesar),
      decoration: const BoxDecoration(
        color: maroon,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(jarakBesar),
          bottomRight: Radius.circular(jarakBesar),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            sapaan,
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 12),
          const Text(
            'Ada fasilitas yang perlu diperbaiki?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Laporkan kendala fasilitas kampus agar tim Sarpras '
            'dapat segera menanganinya.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: jarakBesar),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: onBuatLaporan,
              icon: const Icon(Icons.add),
              label: const Text('Buat Laporan'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: maroon,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final String label;
  final int nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: jarakSedang),
        child: Column(
          children: <Widget>[
            Text(
              '$nilai',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: warna,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: teksSekunder),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuLaporan extends StatelessWidget {
  const _KartuLaporan({required this.laporan, required this.onTap});

  final Laporan laporan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(jarakSedang),
          child: Row(
            children: <Widget>[
              const Icon(Icons.report_outlined, color: maroon, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      laporan.lokasi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: teksUtama,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${laporan.kategori} • ${formatTanggal(laporan.tanggal)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: teksSekunder,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: jarakKecil),
              LabelStatus(status: laporan.status),
            ],
          ),
        ),
      ),
    );
  }
}
