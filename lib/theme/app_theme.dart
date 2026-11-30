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

const Color latarHalaman = Color(0xFFF6F7F9);
const Color teksUtama = Color(0xFF1F2233);
const Color teksSekunder = Color(0xFF6B7280);
const Color garisNetral = Color(0xFFE3E7EE);
const Color isianLatar = Color(0xFFF8F9FC);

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

/// Bayangan tipis untuk kartu. Sengaja lembut: kartu putih di atas latar
/// abu-abu sudah terpisah oleh warnanya, bayangan hanya menambah kedalaman.
const List<BoxShadow> bayanganLembut = <BoxShadow>[
  BoxShadow(
    color: Color(0x0D1F2233),
    blurRadius: 20,
    offset: Offset(0, 6),
  ),
];

/// Sudut kartu. Satu angka dipakai di seluruh aplikasi supaya konsisten.
const double radiusKartu = 16;
const double radiusIsian = 12;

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
    fontFamily: 'Arial',
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: teksUtama,
        height: 1.25,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: teksUtama,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: teksUtama, height: 1.5),
      bodySmall: TextStyle(fontSize: 12, color: teksSekunder, height: 1.5),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: teksUtama,
      surfaceTintColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: teksUtama,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        fontFamily: 'Arial',
        letterSpacing: -0.2,
      ),
      iconTheme: IconThemeData(color: teksUtama),
      shape: Border(bottom: BorderSide(color: garisNetral)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isianLatar,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      labelStyle: const TextStyle(color: teksSekunder, fontSize: 13.5),
      floatingLabelStyle: const TextStyle(
        color: maroon,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: teksSekunder, fontSize: 13.5),
      helperStyle: const TextStyle(color: teksSekunder, fontSize: 11.5),
      prefixIconColor: teksSekunder,
      suffixIconColor: teksSekunder,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
        borderSide: const BorderSide(color: garisNetral),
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
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          fontFamily: 'Arial',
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
          fontFamily: 'Arial',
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
          fontFamily: 'Arial',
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
        side: const BorderSide(color: garisNetral),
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
          fontFamily: 'Arial',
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
      backgroundColor: maroonGelap,
      indicatorColor: Colors.white.withValues(alpha: 0.16),
      selectedIconTheme: const IconThemeData(color: Colors.white, size: 22),
      unselectedIconTheme: IconThemeData(
        color: Colors.white.withValues(alpha: 0.72),
        size: 22,
      ),
      selectedLabelTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        fontFamily: 'Arial',
      ),
      unselectedLabelTextStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.78),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        fontFamily: 'Arial',
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusIsian),
      ),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontFamily: 'Arial',
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: teksUtama,
        fontFamily: 'Arial',
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.55,
        color: teksSekunder,
        fontFamily: 'Arial',
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: maroon),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      side: const BorderSide(color: garisNetral),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      labelStyle: const TextStyle(
        fontSize: 13,
        color: teksSekunder,
        fontFamily: 'Arial',
      ),
    ),
  );
}
