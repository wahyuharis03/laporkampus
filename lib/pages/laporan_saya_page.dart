import 'package:flutter/material.dart';

import '../data/data_laporan.dart';
import '../layanan/layanan_data.dart';
import '../layanan/lingkup_data.dart';
import '../layanan/pesan_galat.dart';
import '../theme/app_theme.dart';
import '../utils/filter_laporan.dart';
import '../widgets/gerak.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/label_status.dart';
import 'detail_laporan_page.dart';
import 'form_laporan_page.dart';

/// Halaman Laporan Saya (H4 pada sitemap Minggu 3).
///
/// Sejak Minggu 10 daftar ini berasal dari Firestore dan hanya memuat
/// dokumen milik pengguna yang sedang masuk.
///
/// Sejak Minggu 11 setiap kartu punya menu Ubah dan Hapus, aktif hanya
/// selama status laporan masih Menunggu.
///
/// Sejak Minggu 13 halaman ini bisa dicari dan disaring. Kata kunci dan chip
/// status memakai satu fungsi penyaring yang sama di `utils/filter_laporan.dart`,
/// sedangkan angka pada chip dihitung dari daftar lengkap supaya tidak
/// berubah saat pengguna memfilter.
class LaporanSayaPage extends StatefulWidget {
  const LaporanSayaPage({
    super.key,
    required this.uid,
    this.kataKunciAwal = '',
  });

  final String uid;

  /// Kata kunci yang sudah terisi saat halaman pertama tampil.
  ///
  /// Bawaannya kosong, sehingga pemakaian normal tidak berubah. Dipakai
  /// pratinjau untuk memotret keadaan "pencarian tanpa hasil" — keadaan itu
  /// hanya muncul setelah pengguna mengetik, jadi tanpa parameter ini tidak
  /// bisa ditangkap tanpa meniru ketikan.
  final String kataKunciAwal;

  @override
  State<LaporanSayaPage> createState() => _LaporanSayaPageState();
}

class _LaporanSayaPageState extends State<LaporanSayaPage> {
  /// Lebar kolom isi. Dipakai juga oleh AppBar supaya judulnya sejajar.
  static const double _lebarKonten = 1040;

  /// Di atas lebar ini kartu disusun dua kolom. Diukur dari lebar yang
  /// tersedia untuk daftar, bukan lebar jendela, supaya sidebar ikut
  /// diperhitungkan.
  static const double _batasDuaKolom = 860;

  /// Tinggi kartu pada grid. Dipatok, bukan memakai rasio.
  ///
  /// `childAspectRatio` membuat tinggi bergantung pada lebar, sehingga kartu
  /// meluber begitu judul atau deskripsi bertambah panjang (materi Minggu 13
  /// bagian 7). Angka ini diambil dari tinggi isi kartu ditambah ruang
  /// cadangan untuk judul satu baris yang lebih panjang.
  static const double _tinggiKartuGrid = 164;

  String? _filter;
  String _kataKunci = '';
  final TextEditingController _kendaliCari = TextEditingController();
  Stream<List<Laporan>>? _stream;

  /// Berapa kali pengguna menekan "Coba lagi".
  ///
  /// Hanya dipakai sebagai `ValueKey` pada [StreamBuilder].
  ///
  /// Catatan jujur soal perlunya kunci ini: [StreamBuilder] sudah membuka
  /// langganan baru bila objek `stream` yang diterimanya berbeda, dan
  /// [_cobaLagi] memang membuat objek baru — jadi pada kode hari ini
  /// pemulihan sebenarnya sudah berjalan tanpa kunci. Kunci dipasang supaya
  /// hal itu tidak bergantung pada satu detail: begitu `LayananData` suatu
  /// saat mengembalikan stream yang sama (mis. disimpan di cache), tanpa
  /// kunci StreamBuilder akan tetap memakai langganan yang sudah berakhir
  /// dengan galat. Dengan kunci, elemen lama dibuang dan dibangun ulang
  /// (materi Minggu 14 slide 11).
  int _percobaan = 0;

  @override
  void initState() {
    super.initState();

    // Dirapikan dengan fungsi yang sama seperti ketikan pengguna, supaya
    // "  Kolam  " dan "kolam" menyaring dengan cara yang persis sama.
    _kataKunci = rapikanKataKunci(widget.kataKunciAwal);
    _kendaliCari.text = widget.kataKunciAwal.trim();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LingkupData.of(context).layanan.streamLaporanSaya(widget.uid);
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

  /// Membuka langganan baru ke Firestore setelah pengguna menekan "Coba lagi".
  ///
  /// Dua hal dilakukan bersamaan: stream diganti dengan yang baru, dan
  /// [_percobaan] dinaikkan supaya StreamBuilder dibangun ulang dari nol.
  /// Yang pertama sudah cukup hari ini; yang kedua menjaga pemulihan tetap
  /// bekerja bila kelak layanan mengembalikan stream yang sama.
  void _cobaLagi() {
    setState(() {
      _percobaan++;
      _stream = LingkupData.of(context).layanan.streamLaporanSaya(widget.uid);
    });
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

  Future<void> _bukaUbah(Laporan laporan) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return FormLaporanPage(laporanAwal: laporan, uid: widget.uid);
        },
      ),
    );
  }

  Future<void> _konfirmasiHapus(Laporan laporan) async {
    // Diambil sebelum await: setelah dialog ditutup, context bisa saja
    // sudah tidak terpasang lagi.
    final LayananData layanan = LingkupData.of(context).layanan;
    final ScaffoldMessengerState pesan = ScaffoldMessenger.of(context);

    // Dialog menyebut data yang akan hilang, bukan sekadar "hapus?".
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus laporan?'),
          content: Text(
            '${laporan.lokasi} — ${laporan.kategori} pada '
            '${formatTanggal(laporan.tanggal)} akan dihapus permanen. '
            'Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    // Batal, atau dialog ditutup dengan Esc/klik luar: showDialog
    // mengembalikan null, dan tidak ada permintaan yang dikirim ke server.
    if (yakin != true) return;

    try {
      await layanan.hapusLaporan(laporan.id);
      pesan.showSnackBar(
        SnackBar(
          content: Text('Laporan ${laporan.lokasi} dihapus.'),
          backgroundColor: warnaBerhasil,
        ),
      );
    } catch (e) {
      pesan.showSnackBar(
        SnackBar(
          content: Text(pesanDariGalat(e)),
          backgroundColor: warnaGalat,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Halaman ini hidup di dalam kerangka ber-sidebar, jadi lebar sidebar
    // ikut diperhitungkan. Tanpa itu judul AppBar bergeser ke kanan
    // sekitar 120 px dari kolom isinya pada layar lebar.
    final bool adaRail = MediaQuery.sizeOf(context).width >= 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Saya'),
        titleSpacing: tepiJudul(context, _lebarKonten, adaRail: adaRail),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _lebarKonten),
          // StreamBuilder membungkus seluruh isi, bukan hanya daftar.
          // Alasannya: angka pada chip harus dihitung dari daftar lengkap,
          // dan daftar lengkap itu baru tersedia di dalam snapshot.
          child: StreamBuilder<List<Laporan>>(
            key: ValueKey<int>(_percobaan),
            stream: _stream,
            builder: (
              BuildContext context,
              AsyncSnapshot<List<Laporan>> snapshot,
            ) {
              final List<Laporan> semua = snapshot.data ?? const <Laporan>[];
              final Map<String, int> jumlah = hitungStatus(semua);
              final List<Laporan> hasil = saringLaporan(
                semua,
                kataKunci: _kataKunci,
                status: _filter ?? semuaStatus,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Kepala(
                    kendaliCari: _kendaliCari,
                    kataKunci: _kataKunci,
                    status: _filter,
                    jumlah: jumlah,
                    onKataKunci: _ubahKataKunci,
                    onBersihkan: _bersihkanPencarian,
                    onStatus: (String? status) {
                      setState(() => _filter = status);
                    },
                  ),
                  Expanded(child: _isi(snapshot, semua, hasil)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Bagian yang berganti-ganti: galat, memuat, kosong, daftar, atau grid.
  Widget _isi(
    AsyncSnapshot<List<Laporan>> snapshot,
    List<Laporan> semua,
    List<Laporan> hasil,
  ) {
    if (snapshot.hasError) {
      // Keadaan galat wajib punya jalan keluar. Sebelum Minggu 14 layar ini
      // hanya menampilkan kalimat, sehingga pengguna yang kehilangan sinyal
      // tidak bisa berbuat apa pun selain menutup aplikasi.
      return KeadaanKosong(
        ikon: Icons.cloud_off_outlined,
        pesan: 'Gagal memuat laporan',
        petunjuk: pesanDariGalat(snapshot.error!),
        labelAksi: 'Coba lagi',
        onAksi: _cobaLagi,
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator(color: maroon));
    }

    // Dua sebab daftar bisa kosong, dan keduanya butuh pesan berbeda.
    // Satu pesan untuk dua keadaan membuat pengguna mengira datanya hilang
    // saat kata kuncinya saja yang tidak cocok (materi Minggu 13 bagian 6).
    if (semua.isEmpty) {
      return const KeadaanKosong(
        ikon: Icons.inbox_outlined,
        pesan: 'Belum ada laporan',
        petunjuk: 'Laporan yang Anda kirim akan muncul di sini.',
      );
    }
    if (hasil.isEmpty) {
      return const KeadaanKosong(
        ikon: Icons.search_off,
        pesan: 'Tidak ada laporan yang cocok',
        petunjuk: 'Ubah kata kunci atau pilih status lain. Kata kunci '
            'dicocokkan ke lokasi, kategori, deskripsi, dan tanggal.',
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints batas) {
        // Satu pohon widget, dua tata letak. Ambangnya diukur dari lebar
        // yang tersedia, bukan lebar jendela, supaya sidebar ikut dihitung.
        if (batas.maxWidth >= _batasDuaKolom) {
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: _tinggiKartuGrid,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: hasil.length,
            itemBuilder: (BuildContext context, int index) {
              return _kartu(hasil[index], penuh: true);
            },
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          itemCount: hasil.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (BuildContext context, int index) {
            return _kartu(hasil[index], penuh: false);
          },
        );
      },
    );
  }

  Widget _kartu(Laporan laporan, {required bool penuh}) {
    return _KartuLaporanSaya(
      laporan: laporan,
      penuh: penuh,
      onTap: () => _bukaDetail(laporan),
      onUbah: () => _bukaUbah(laporan),
      onHapus: () => _konfirmasiHapus(laporan),
    );
  }
}

/// Keterangan halaman, bilah cari, dan chip status.
///
/// Chip disusun dengan [Wrap], bukan deretan mendatar yang bisa digeser.
/// Dengan Wrap, seluruh pilihan tetap terlihat pada layar sempit tanpa
/// perlu digeser lebih dulu.
class _Kepala extends StatelessWidget {
  const _Kepala({
    required this.kendaliCari,
    required this.kataKunci,
    required this.status,
    required this.jumlah,
    required this.onKataKunci,
    required this.onBersihkan,
    required this.onStatus,
  });

  final TextEditingController kendaliCari;
  final String kataKunci;
  final String? status;
  final Map<String, int> jumlah;
  final ValueChanged<String> onKataKunci;
  final VoidCallback onBersihkan;
  final ValueChanged<String?> onStatus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Kelola semua laporan yang pernah Anda buat.',
            style: TextStyle(fontSize: 13, color: teksSekunder),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: kendaliCari,
            onChanged: onKataKunci,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari lokasi, kategori, atau deskripsi',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              suffixIcon: kataKunci.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Bersihkan pencarian',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: onBersihkan,
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _ChipFilter(
                label: 'Semua',
                jumlah: jumlah[kunciTotal] ?? 0,
                aktif: status == null,
                onTap: () => onStatus(null),
              ),
              for (final String nama in daftarStatus)
                _ChipFilter(
                  label: nama,
                  jumlah: jumlah[nama] ?? 0,
                  aktif: status == nama,
                  onTap: () => onStatus(nama),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu laporan dengan menu aksi.
///
/// Menu dinonaktifkan bila status bukan Menunggu. Ini lapisan pertama dari
/// tiga lapis pengaman (materi Minggu 11 slide 11) — lapisan yang boleh
/// dilewati siapa pun, karena itu lapisan layanan dan Rules tetap memeriksa
/// hal yang sama.
class _KartuLaporanSaya extends StatelessWidget {
  const _KartuLaporanSaya({
    required this.laporan,
    required this.penuh,
    required this.onTap,
    required this.onUbah,
    required this.onHapus,
  });

  final Laporan laporan;

  /// Benar bila kartu berada di dalam sel grid yang tingginya sudah dipatok.
  /// Saat itu isi kartu disebar sampai dasar sel; pada daftar biasa kartu
  /// cukup setinggi isinya.
  final bool penuh;
  final VoidCallback onTap;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    // Bayangan digambar oleh KartuAngkat, bukan oleh Card. Dengan begitu
    // kartu bisa terangkat saat disorot kursor tanpa kehilangan jenis
    // widget Card yang dipakai widget test untuk menemukan kartu ini.
    return KartuAngkat(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: penuh ? MainAxisSize.max : MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: maroon.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.report_outlined,
                        color: maroon,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 1),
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
                          const SizedBox(height: 5),
                          Text(
                            '${laporan.kategori} • '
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
                    PopupMenuButton<String>(
                      tooltip: laporan.bisaDiubah
                          ? 'Ubah atau hapus'
                          : 'Hanya laporan berstatus Menunggu yang dapat diubah',
                      enabled: laporan.bisaDiubah,
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      icon: Icon(
                        Icons.more_vert,
                        color: laporan.bisaDiubah ? teksSekunder : garisNetral,
                      ),
                      onSelected: (String nilai) {
                        if (nilai == 'ubah') onUbah();
                        if (nilai == 'hapus') onHapus();
                      },
                      itemBuilder: (BuildContext context) {
                        return const <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'ubah',
                            child: Text('Ubah'),
                          ),
                          PopupMenuItem<String>(
                            value: 'hapus',
                            child: Text('Hapus'),
                          ),
                        ];
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    laporan.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: teksSekunder,
                    ),
                  ),
                ),
                // Pada grid, baris status didorong ke dasar sel supaya
                // kartu yang berdampingan punya garis dasar yang sama.
                if (penuh) const Spacer() else const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    children: <Widget>[
                      LabelStatus(status: laporan.status),
                      const Spacer(),
                      const Text(
                        'Lihat detail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: maroon,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: maroon,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipFilter extends StatelessWidget {
  const _ChipFilter({
    required this.label,
    required this.jumlah,
    required this.aktif,
    required this.onTap,
  });

  final String label;

  /// Jumlah laporan berstatus ini, dihitung dari daftar lengkap.
  final int jumlah;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Jarak antarchip diatur Wrap, jadi chip tidak lagi menambah margin
    // sendiri di kanan.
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
      side: BorderSide(
        color: aktif ? maroon : garisNetral,
      ),
    );
  }
}
