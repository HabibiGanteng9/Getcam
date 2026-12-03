import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design system GetCam.
///
/// Satu sumber warna, radius, dan tipografi. Layar tidak boleh menulis
/// `Color(0x...)` sendiri kecuali untuk kasus yang benar-benar khas.
class AppTheme {
  // ==================== WARNA ====================
  static const Color primary = Color(0xFF101B2D);
  static const Color secondary = Color(0xFF1C2D45);

  /// Teks utama. Lebih gelap dari [primary] agar judul tegas di atas putih.
  static const Color ink = Color(0xFF0F172A);
  static const Color inkSoft = Color(0xFF475569);
  static const Color muted = Color(0xFF94A3B8);
  static const Color line = Color(0xFFE2E8F0);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF8FAFC);

  /// Biru identitas GetCam. Dipakai untuk isian besar, ilustrasi, dan
  /// penanda merek.
  static const Color accent = Color(0xFF3B82F6);

  /// Satu tingkat lebih pekat dari [accent], untuk tombol, tautan, dan teks
  /// aktif. Kontras dengan putih 5.2:1; [accent] hanya 3.7:1 sehingga tidak
  /// layak dipakai sebagai latar teks putih.
  static const Color accentStrong = Color(0xFF2563EB);

  static const Color accentSoft = Color(0xFFEFF6FF);

  /// Batas tipis untuk blok berlatar [accentSoft].
  static const Color accentLine = Color(0xFFBFDBFE);

  static const Color successGreen = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFF0FDF4);
  static const Color successLine = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningLine = Color(0xFFFDE68A);

  static const Color errorRed = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerLine = Color(0xFFFECACA);

  /// Status netral-informatif (mis. sewa sedang berjalan).
  static const Color info = Color(0xFF0E7490);
  static const Color infoSoft = Color(0xFFECFEFF);

  /// Teks dan ikon di atas latar [primary].
  static const Color onPrimaryMuted = Color(0xFFCBD5E1);
  static const Color onPrimaryAccent = Color(0xFF93C5FD);

  // Nama lama dipertahankan agar layar admin yang belum disentuh tetap jalan.
  static const Color grey = Color(0xFF94A3B8);
  static const Color greyDark = Color(0xFF64748B);
  static const Color white = Colors.white;
  static const Color greyLight = Color(0xFFF8FAFC);
  static const Color background = Color(0xFFF8FAFC);

  // ==================== BENTUK ====================
  static const double radiusCard = 16;
  static const double radiusControl = 12;
  static const double radiusBadge = 6;
  static const double buttonHeight = 50;
  static const double inputHeight = 52;

  // ==================== TEKS ====================
  static TextStyle titleScreen = GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: ink,
  );

  static TextStyle titleSection = GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: ink,
  );

  static TextStyle titleCard = GoogleFonts.poppins(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: ink,
  );

  static TextStyle body = GoogleFonts.poppins(
    fontSize: 13,
    height: 1.55,
    color: inkSoft,
  );

  static TextStyle labelSmall = GoogleFonts.poppins(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: muted,
  );

  static TextStyle caption = GoogleFonts.poppins(
    fontSize: 10,
    height: 1.5,
    color: muted,
  );

  static TextStyle bigNumber = GoogleFonts.poppins(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: ink,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle price = GoogleFonts.poppins(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: ink,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Angka yang harus rata kolom (nominal rupiah, tanggal).
  static TextStyle tabular({
    double fontSize = 13,
    FontWeight weight = FontWeight.w400,
    Color color = ink,
  }) {
    return GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: weight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData get lightTheme {
    final poppinsTextTheme = GoogleFonts.poppinsTextTheme();

    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.poppins().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        primary: accent,
        secondary: primary,
        surface: surface,
        surfaceContainerHighest: canvas,
        error: errorRed,
        onPrimary: white,
        onSecondary: white,
        onSurface: ink,
        onError: white,
      ),
      textTheme: poppinsTextTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      scaffoldBackgroundColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
        iconTheme: const IconThemeData(color: ink, size: 22),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentStrong,
          foregroundColor: white,
          disabledBackgroundColor: const Color(0xFFBFDBFE),
          disabledForegroundColor: white,
          elevation: 0,
          minimumSize: const Size(0, buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: line),
          minimumSize: const Size(0, buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentStrong,
          textStyle: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: GoogleFonts.poppins(fontSize: 14, color: muted),
        labelStyle: GoogleFonts.poppins(fontSize: 13, color: inkSoft),
        floatingLabelStyle: GoogleFonts.poppins(fontSize: 13, color: accent),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: errorRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        prefixIconColor: muted,
        suffixIconColor: muted,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: line),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: line,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accentStrong,
        side: const BorderSide(color: line),
        shape: const StadiumBorder(),
        labelStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: inkSoft,
        ),
        secondaryLabelStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primary,
        contentTextStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
