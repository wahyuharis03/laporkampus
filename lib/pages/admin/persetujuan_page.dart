import 'package:flutter/material.dart';

import '../../data/data_laporan.dart';
import '../../domain/aturan_keputusan.dart';
import '../../layanan/lingkup_data.dart';
import '../../layanan/pesan_galat.dart';
import '../../theme/app_theme.dart';
import '../../utils/filter_laporan.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/label_status.dart';
import 'bilah_admin.dart';

/// Antrean keputusan: satu-satunya tempat status laporan berubah.
///
/// Alur yang ditawarkan mengikuti pekerjaan Sarpras yang sebenarnya:
///
/// - **Menunggu** → *Proses* (laporan diterima dan sedang dikerjakan) atau
///   *Tolak* (tidak akan dikerjakan, wajib beralasan).
/// - **Diproses** → *Selesaikan* atau *Tolak*.
/// - **Selesai / Ditolak** → tidak ada tombol. Keputusan yang sudah
///   diumumkan ke pemohon tidak boleh berubah diam-diam.
///
/// Penolakan selalu meminta alasan minimal [panjangAlasanMinimal] karakter.
/// Aturan itu diperiksa dua kali: di sini agar pengguna melihat pesannya
/// sebelum data dikirim, dan di `pastikanKeputusanSah` agar tidak bisa
/// dilewati.
class PersetujuanPage extends StatefulWidget {
  const PersetujuanPage({super.key, required this.uid});

  final String uid;

  @override
  State<PersetujuanPage> createState() => _PersetujuanPageState();
}

class _PersetujuanPageState extends State<PersetujuanPage> {
  static const double _lebarKonten = 1040;

  Stream<List<Laporan>>? _stream;
  String _filter = statusMenunggu;
  String _kataKunci = '';
  final TextEditingController _kendaliCari = TextEditingController();
  bool _sedangKirim = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LingkupData.of(context).layanan.streamSemuaLaporan();
  }

  @override
  void dispose() {
    _kendaliCari.dispose();
    super.dispose();
  }

  void _ubahKataKunci(String nilai) {
    setState(() => _kataKunci = nilai);
  }

  void _bersihkanPencarian() {
    _kendaliCari.clear();
    setState(() => _kataKunci = '');
  }

  void _cobaLagi() {
    setState(() {
      _stream = LingkupData.of(context).layanan.streamSemuaLaporan();
    });
  }

  Future<void> _putuskan(Laporan laporan, String status, String catatan) async {
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);
    setState(() => _sedangKirim = true);
    try {
      await LingkupData.of(context).layanan.putuskanLaporan(
            id: laporan.id,
            status: status,
            catatan: catatan,
            olehUid: widget.uid,
          );
      pesan.showSnackBar(
        SnackBar(
          content: Text(
            status == statusDitolak
                ? 'Laporan ${laporan.lokasi} ditolak.'
                : 'Laporan ${laporan.lokasi} menjadi $status.',
          ),
          backgroundColor: status == statusDitolak
              ? warnaGalat
              : warnaBerhasil,
        ),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
        ),
      );
    } finally {
      // Tombol harus hidup lagi apa pun hasilnya. Tanpa `finally`, satu
      // kegagalan jaringan membuat seluruh antrean terkunci.
      if (mounted) setState(() => _sedangKirim = false);
    }
  }

  Future<void> _tolak(Laporan laporan) async {
    final String? alasan = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => _DialogAlasanTolak(laporan: laporan),
    );

    if (alasan == null) return;
    await _putuskan(laporan, statusDitolak, alasan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BilahAdmin(
        judul: 'Persetujuan',
        lebarKonten: _lebarKonten,
      ),
      body: StreamBuilder<List<Laporan>>(
        stream: _stream,
        builder: (BuildContext context, AsyncSnapshot<List<Laporan>> snapshot) {
          if (snapshot.hasError) {
            return KeadaanKosong(
              ikon: Icons.cloud_off_outlined,
              pesan: 'Gagal memuat laporan',
              petunjuk: pesanDariGalat(snapshot.error!),
              labelAksi: 'Coba lagi',
              onAksi: _cobaLagi,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: maroon),
            );
          }

          final List<Laporan> semua = snapshot.data ?? const <Laporan>[];
          final List<Laporan> hasil = saringLaporan(
            semua,
            status: _filter,
            kataKunci: _kataKunci,
          );
          // Dipakai untuk membedakan "memang belum ada yang menunggu" dari
          // "ada, tetapi tidak cocok dengan kata kunci".
          final bool adaKunci = rapikanKataKunci(_kataKunci).isNotEmpty;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _lebarKonten),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Putuskan laporan yang masuk dari seluruh pengguna.',
                          style: TextStyle(
                            fontSize: 13,
                            color: teksSekunder,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _kendaliCari,
                          onChanged: _ubahKataKunci,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText:
                                'Cari lokasi, kategori, atau deskripsi',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                            suffixIcon: _kataKunci.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Bersihkan pencarian',
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: _bersihkanPencarian,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final String status in <String>[
                              statusMenunggu,
                              statusDiproses,
                              semuaStatus,
                            ])
                              _ChipSaring(
                                label: status,
                                jumlah: status == semuaStatus
                                    ? semua.length
                                    : hitungLaporan(semua, status: status),
                                aktif: _filter == status,
                                onTap: () => setState(() => _filter = status),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: hasil.isEmpty
                        ? (adaKunci
                            ? KeadaanKosong(
                                ikon: Icons.search_off_outlined,
                                pesan: 'Tidak ada laporan yang cocok',
                                petunjuk: 'Coba kata kunci lain, atau ubah '
                                    'status di atas.',
                                labelAksi: 'Bersihkan pencarian',
                                onAksi: _bersihkanPencarian,
                              )
                            : KeadaanKosong(
                                ikon: Icons.done_all_outlined,
                                pesan: _filter == statusMenunggu
                                    ? 'Tidak ada laporan yang menunggu'
                                    : 'Tidak ada laporan pada status ini',
                                petunjuk: _filter == statusMenunggu
                                    ? 'Semua laporan yang masuk sudah '
                                        'diputuskan.'
                                    : 'Pilih status lain untuk melihat '
                                        'laporan lainnya.',
                                labelAksi:
                                    _filter == semuaStatus ? null : 'Lihat semua',
                                onAksi: _filter == semuaStatus
                                    ? null
                                    : () =>
                                        setState(() => _filter = semuaStatus),
                              ))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            itemCount: hasil.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (BuildContext context, int i) {
                              return _KartuAntrean(
                                laporan: hasil[i],
                                sedangKirim: _sedangKirim,
                                onProses: () => _putuskan(
                                  hasil[i],
                                  statusDiproses,
                                  '',
                                ),
                                onSelesai: () => _putuskan(
                                  hasil[i],
                                  statusSelesai,
                                  hasil[i].catatanAdmin,
                                ),
                                onTolak: () => _tolak(hasil[i]),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dialog alasan penolakan.
///
/// Dibuat sebagai widget berstatus sendiri, bukan `StatefulBuilder` di dalam
/// method, karena [TextEditingController] harus dibuang pada saat yang tepat.
/// Sebelumnya pengendali dibuat di dalam method lalu dibuang setelah
/// `showDialog` selesai — padahal dialognya masih beranimasi menutup dan
/// masih membangun ulang kolom teks. Flutter menolak itu dengan
/// "A TextEditingController was used after being disposed", dan di aplikasi
/// sungguhan gejalanya adalah layar merah saat pengguna menekan Batal.
///
/// Dengan widget sendiri, `dispose()` dipanggil Flutter tepat setelah dialog
/// benar-benar dilepas dari pohon.
class _DialogAlasanTolak extends StatefulWidget {
  const _DialogAlasanTolak({required this.laporan});

  final Laporan laporan;

  @override
  State<_DialogAlasanTolak> createState() => _DialogAlasanTolakState();
}

class _DialogAlasanTolakState extends State<_DialogAlasanTolak> {
  final TextEditingController _kendali = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _kendali.dispose();
    super.dispose();
  }

  void _kirim() {
    final String isi = _kendali.text.trim();
    if (isi.length < panjangAlasanMinimal) {
      setState(() => _galat = 'Minimal $panjangAlasanMinimal karakter.');
      return;
    }
    Navigator.pop(context, isi);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak laporan?'),
      // Bisa digulir: dengan papan ketik terbuka di ponsel, ruang yang
      // tersisa untuk dialog bisa lebih pendek daripada isinya.
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${widget.laporan.lokasi} — ${widget.laporan.kategori}. '
              'Alasan ini akan dibaca pemohon, jadi tulis apa yang perlu '
              'diperbaiki.',
            ),
            const SizedBox(height: jarakSedang),
            TextField(
              controller: _kendali,
              autofocus: true,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _kirim(),
              decoration: InputDecoration(
                labelText: 'Alasan penolakan *',
                hintText: 'Mis. kerusakan sudah diperbaiki pekan lalu',
                errorText: _galat,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _kirim,
          child: const Text('Tolak laporan'),
        ),
      ],
    );
  }
}

class _ChipSaring extends StatelessWidget {
  const _ChipSaring({
    required this.label,
    required this.jumlah,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final int jumlah;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('$label ($jumlah)'),
      selected: aktif,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
        color: aktif ? Colors.white : teksSekunder,
      ),
      selectedColor: maroon,
      backgroundColor: Colors.white,
      side: BorderSide(color: aktif ? maroon : garisNetral),
    );
  }
}

/// Satu laporan di antrean, beserta aksi yang sesuai statusnya.
class _KartuAntrean extends StatelessWidget {
  const _KartuAntrean({
    required this.laporan,
    required this.sedangKirim,
    required this.onProses,
    required this.onSelesai,
    required this.onTolak,
  });

  final Laporan laporan;
  final bool sedangKirim;
  final VoidCallback onProses;
  final VoidCallback onSelesai;
  final VoidCallback onTolak;

  @override
  Widget build(BuildContext context) {
    final bool bisaProses = laporan.status == statusMenunggu;
    final bool bisaSelesai = laporan.status == statusDiproses;
    final bool sudahFinal = laporan.status == statusSelesai ||
        laporan.status == statusDitolak;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        laporan.lokasi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: teksUtama,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${laporan.kategori} • ${laporan.urgensi} • '
                        '${formatTanggal(laporan.tanggal)} • '
                        '${laporan.jumlahUnit} unit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: teksSekunder,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                LabelStatus(status: laporan.status),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              laporan.deskripsi,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: teksSekunder,
              ),
            ),
            // Catatan pengelola ditampilkan kembali di sini supaya keputusan
            // yang sudah diambil tetap terbaca, bukan hanya tersimpan.
            if (laporan.catatanAdmin.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isianLatar,
                  borderRadius: BorderRadius.circular(radiusIsian),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.sticky_note_2_outlined,
                      size: 16,
                      color: teksSekunder,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        laporan.catatanAdmin,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: teksSekunder,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!sudahFinal) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  if (bisaProses)
                    FilledButton.icon(
                      onPressed: sedangKirim ? null : onProses,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Proses'),
                    ),
                  if (bisaSelesai)
                    FilledButton.icon(
                      onPressed: sedangKirim ? null : onSelesai,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Selesaikan'),
                    ),
                  OutlinedButton.icon(
                    onPressed: sedangKirim ? null : onTolak,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
