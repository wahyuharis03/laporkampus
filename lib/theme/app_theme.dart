import 'package:flutter/material.dart';

/// Palet dan ukuran dari style guide mini Minggu 4.
///
/// Warna primer tetap maroon. Yang ditambahkan hanya dua turunannya
/// ([maroonGelap] dan [maroonCerah]) untuk gradien pada kepala halaman.
/// Tambahan ini tidak menambah warna baru pada identitas: ketiganya masih
/// keluarga maroon yang sama, sehingga aturan "palet dibatasi" tetap berlaku.
const Color maroon = Color(0xFF800020);
const Color maroonGelap = Color(0xFF530016);
const Color maroonCerah = Color(0xFFA8143F);

const Color latarHalaman = Color(0xFFF4F5F8);
const Color teksUtama = Color(0xFF161A2B);
const Color teksSekunder = Color(0xFF6B7280);
const Color garisNetral = Color(0xFFE8EBF1);
const Color isianLatar = Color(0xFFF6F7FA);

const Color warnaBerhasil = Color(0xFF15803D);
const Color warnaMenunggu = Color(0xFFD97706);
const Color warnaGalat = Color(0xFFDC2626);

/// Jarak mengikuti kelipatan 8 seperti aturan layout Minggu 4.
const double jarakKecil = 8;
const double jarakSedang = 16;
const double jarakBesar = 24;

/// Gradien kepala halaman. Arahnya dari kiri atas ke kanan bawah supaya
/// kartu terasa punya sumber cahaya, bukan sekadar blok warna rata.
const LinearGradient gradienMaroon = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[maroonCerah, maroon, maroonGelap],
  stops: <double>[0, 0.55, 1],
);

/// Gradien sidebar. Lebih gelap daripada kepala halaman supaya isi konten
/// tetap jadi titik terang, dan diberi arah tegak agar terasa seperti panel
/// yang punya kedalaman, bukan bidang cat rata.
const LinearGradient gradienRail = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: <Color>[Color(0xFF6E001C), Color(0xFF4C0014)],
  stops: <double>[0, 1],
);

/// Bayangan kartu berlapis tiga: satu garis tipis untuk tepi, satu sedang
/// untuk kedalaman, satu lebar untuk kesan mengambang. Satu lapis saja
/// terlihat seperti garis kabur; tiga lapis meniru cahaya ruangan.
const List<BoxShadow> bayanganKartu = <BoxShadow>[
  BoxShadow(color: Color(0x0A111827), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x0F111827), blurRadius: 14, offset: Offset(0, 6)),
  BoxShadow(color: Color(0x08111827), blurRadius: 40, offset: Offset(0, 20)),
];

/// Bayangan saat kursor berada di atas kartu. Lebih dalam dan lebih jauh,
/// sehingga kartu terlihat terangkat tanpa perlu mengubah ukurannya.
const List<BoxShadow> bayanganAngkat = <BoxShadow>[
  BoxShadow(color: Color(0x0F111827), blurRadius: 4, offset: Offset(0, 2)),
  BoxShadow(color: Color(0x1A111827), blurRadius: 24, offset: Offset(0, 12)),
  BoxShadow(color: Color(0x0F111827), blurRadius: 56, offset: Offset(0, 28)),
];

/// Sudut. Dibuat bertingkat supaya ada kontras besar-kecil: panel paling
/// lunak, kartu sedang, isian paling tegas.
const double radiusHero = 26;
const double radiusKartu = 20;
const double radiusIsian = 14;

/// Nama keluarga huruf. Berkasnya ada di assets/fonts dan didaftarkan pada
/// pubspec.yaml.
const String keluargaHuruf = 'PlusJakartaSans';

/// Lebar sidebar pada layar lebar. Dipakai juga untuk menghitung jarak judul
/// AppBar agar sejajar dengan kolom konten yang ditengahkan.
const double lebarRail = 248;

/// Jarak kiri judul AppBar supaya sejajar dengan kolom konten.
///
/// Nilai ini dipasang pada `AppBar.titleSpacing`. Konten tiap halaman
/// dibatasi [lebarKonten] lalu ditengahkan; tanpa perhitungan ini judul
/// AppBar menempel di tepi layar dan terlihat lepas dari isinya pada
/// monitor lebar.
double tepiJudul(
  BuildContext context,
  double lebarKonten, {
  bool adaTombolKembali = false,
  bool adaRail = false,
}) {
  final double lebarLayar = MediaQuery.sizeOf(context).width;
  final double lebarSisa = adaRail ? lebarLayar - lebarRail : lebarLayar;
  final double tepi = (lebarSisa - lebarKonten) / 2;
  double hasil = tepi > 20 ? tepi : 20;
  if (adaTombolKembali) {
    // Tombol kembali menempati slot leading selebar 56 px, sehingga judul
    // baru dimulai setelah jarak itu. Dikurangi supaya tetap sejajar.
    hasil -= 56;
    if (hasil < 0) hasil = 0;
  }
  return hasil;
}

ThemeData buildTemaLaporKampus() {
  final ColorScheme skema = ColorScheme.fromSeed(seedColor: maroon).copyWith(
    primary: maroon,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: teksUtama,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: skema,
    scaffoldBackgroundColor: latarHalaman,
    fontFamily: keluargaHuruf,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: teksUtama,
        height: 1.25,
        letterSpacing: -0.6,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: teksUtama,
        letterSpacing: -0.2,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: teksUtama, height: 1.55),
      bodySmall: TextStyle(fontSize: 12, color: teksSekunder, height: 1.5),
    ),
    // AppBar dibiarkan tanpa garis bawah. Pemisahan dari isi dibuat oleh
    // jarak, bukan oleh garis, supaya terasa lebih lapang.
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: teksUtama,
      surfaceTintColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: teksUtama,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        fontFamily: keluargaHuruf,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: teksUtama),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isianLatar,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      // Tinggi baris ditulis eksplisit supaya jarak antarbaris tetap sama
      // ketika huruf diganti. Plus Jakarta Sans punya ascender lebih tinggi
      // daripada Arial, dan tanpa angka ini tinggi label ikut berubah-ubah
      // mengikuti metrik huruf.
      labelStyle: const TextStyle(
        color: teksSekunder,
        fontSize: 13.5,
        height: 1.4,
      ),
      floatingLabelStyle: const TextStyle(
        color: maroon,
        fontSize: 13,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(
        color: teksSekunder,
        fontSize: 13.5,
        height: 1.4,
      ),
      helperStyle: const TextStyle(color: teksSekunder, fontSize: 11.5),
      prefixIconColor: teksSekunder,
      suffixIconColor: teksSekunder,
      // Isian memakai latar saja tanpa garis, lalu garis maroon muncul saat
      // fokus. Cara ini membuat formulir terlihat lebih ringan daripada
      // kotak bergaris di semua keadaan.
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: const BorderSide(color: garisNetral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: const BorderSide(color: maroon, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: const BorderSide(color: warnaGalat),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: const BorderSide(color: warnaGalat, width: 1.6),
      ),
      errorStyle: const TextStyle(color: warnaGalat, fontSize: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: maroon,
        foregroundColor: Colors.white,
        disabledBackgroundColor: maroon.withValues(alpha: 0.35),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          fontFamily: keluargaHuruf,
          letterSpacing: -0.1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusIsian),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: maroon,
        minimumSize: const Size(0, 48),
        side: BorderSide(color: maroon.withValues(alpha: 0.45)),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: keluargaHuruf,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusIsian),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: maroon,
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: keluargaHuruf,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusKartu),
      ),
    ),
    dividerTheme: const DividerThemeData(color: garisNetral, thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      indicatorColor: maroon.withValues(alpha: 0.10),
      elevation: 0,
      height: 70,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => TextStyle(
          fontSize: 12,
          fontFamily: keluargaHuruf,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? maroon : teksSekunder,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected) ? maroon : teksSekunder,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.white.withValues(alpha: 0.15),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      selectedIconTheme: const IconThemeData(color: Colors.white, size: 22),
      unselectedIconTheme: IconThemeData(
        color: Colors.white.withValues(alpha: 0.70),
        size: 22,
      ),
      selectedLabelTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        fontFamily: keluargaHuruf,
        letterSpacing: -0.1,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.76),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        fontFamily: keluargaHuruf,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: teksUtama,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
      ),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontFamily: keluargaHuruf,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: teksUtama,
        fontFamily: keluargaHuruf,
        letterSpacing: -0.3,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.55,
        color: teksSekunder,
        fontFamily: keluargaHuruf,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: maroon),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      labelStyle: const TextStyle(
        fontSize: 13,
        color: teksSekunder,
        fontFamily: keluargaHuruf,
      ),
    ),
  );
}
