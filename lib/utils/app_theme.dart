import 'package:flutter/material.dart';

/// Tema aplikasi terang dan gelap dari palet SmartRoom.
///
/// Kegunaan: semua halaman memakai warna yang sama sehingga tampilan
/// konsisten, dan mode gelap cukup diganti lewat SettingsState.
/// Halaman tidak menulis warna langsung, tetapi memakai colorScheme.
class AppTheme {
  AppTheme._();

  /// Palet SmartRoom: abu muda, krem, kelabu pasir, dan hitam.
  static const Color abuMuda = Color(0xFFF2F2F2);
  static const Color krem = Color(0xFFEAE4D5);
  static const Color kelabuPasir = Color(0xFFB6B09F);
  static const Color hitam = Color(0xFF000000);

  /// Sudut membulat kartu dan panel, serta tombol dan kolom isian.
  static const double sudutKartu = 16;
  static const double sudutTombol = 12;

  static ThemeData terang() => _buat(_skemaTerang());

  static ThemeData gelap() => _buat(_skemaGelap());

  /// Warna peringatan di atas PanelUtama. Panel berwarna kebalikan dari
  /// halaman (hitam di mode terang, krem di mode gelap), jadi
  /// colorScheme.error kurang terbaca di sana.
  static Color peringatanDiPanel(ColorScheme skema) =>
      skema.brightness == Brightness.light
          ? const Color(0xFFFFB4AB)
          : const Color(0xFFBA1A1A);

  /// Latar abu muda, kartu krem, tombol hitam. Kelabu pasir terlalu terang
  /// untuk teks, jadi teks sekunder memakai turunan yang lebih tua agar
  /// kontrasnya minimal 4,5:1.
  static ColorScheme _skemaTerang() => ColorScheme.fromSeed(
        seedColor: kelabuPasir,
        dynamicSchemeVariant: DynamicSchemeVariant.neutral,
      ).copyWith(
        primary: hitam,
        onPrimary: abuMuda,
        primaryContainer: kelabuPasir,
        onPrimaryContainer: hitam,
        secondary: kelabuPasir,
        onSecondary: hitam,
        secondaryContainer: kelabuPasir,
        onSecondaryContainer: hitam,
        tertiary: const Color(0xFF625D4E),
        onTertiary: abuMuda,
        surface: abuMuda,
        onSurface: hitam,
        onSurfaceVariant: const Color(0xFF4A463C),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: krem,
        surfaceContainer: krem,
        surfaceContainerHigh: const Color(0xFFE2DBC9),
        surfaceContainerHighest: const Color(0xFFD9D2BE),
        outline: const Color(0xFF625D4E),
        outlineVariant: const Color(0xFFCFC9B8),
        inverseSurface: hitam,
        onInverseSurface: abuMuda,
        inversePrimary: krem,
        surfaceTint: Colors.transparent,
      );

  /// Latar hitam, teks abu muda, tombol krem.
  static ColorScheme _skemaGelap() => ColorScheme.fromSeed(
        seedColor: kelabuPasir,
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.neutral,
      ).copyWith(
        primary: krem,
        onPrimary: hitam,
        primaryContainer: const Color(0xFF4A463C),
        onPrimaryContainer: krem,
        secondary: kelabuPasir,
        onSecondary: hitam,
        secondaryContainer: const Color(0xFF5C574A),
        onSecondaryContainer: abuMuda,
        tertiary: kelabuPasir,
        onTertiary: hitam,
        surface: hitam,
        onSurface: abuMuda,
        onSurfaceVariant: const Color(0xFFCFC9B8),
        surfaceContainerLowest: hitam,
        surfaceContainerLow: const Color(0xFF1A1915),
        surfaceContainer: const Color(0xFF22201B),
        surfaceContainerHigh: const Color(0xFF2B2923),
        surfaceContainerHighest: const Color(0xFF35322B),
        outline: kelabuPasir,
        outlineVariant: const Color(0xFF45413A),
        inverseSurface: krem,
        onInverseSurface: hitam,
        inversePrimary: hitam,
        surfaceTint: Colors.transparent,
      );

  static ThemeData _buat(ColorScheme skema) {
    final bentukTombol = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sudutTombol));

    OutlineInputBorder garis(Color warna, [double tebal = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(sudutTombol),
          borderSide: BorderSide(color: warna, width: tebal),
        );

    return ThemeData(
      colorScheme: skema,
      useMaterial3: true,
      scaffoldBackgroundColor: skema.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: skema.surface,
        foregroundColor: skema.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: skema.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(sudutKartu)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: skema.primary,
        foregroundColor: skema.onPrimary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48), shape: bentukTombol),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: bentukTombol,
          side: BorderSide(color: skema.outlineVariant),
          backgroundColor: skema.surfaceContainerLow,
          selectedBackgroundColor: skema.primary,
          selectedForegroundColor: skema.onPrimary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(shape: bentukTombol)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: skema.surfaceContainerLow,
        border: garis(skema.outlineVariant),
        enabledBorder: garis(skema.outlineVariant),
        focusedBorder: garis(skema.primary, 2),
        errorBorder: garis(skema.error),
        focusedErrorBorder: garis(skema.error, 2),
      ),
      // Chip terpilih berwarna penuh agar filter aktif langsung terlihat.
      chipTheme: ChipThemeData(
        showCheckmark: false,
        color: WidgetStateProperty.resolveWith((status) =>
            status.contains(WidgetState.selected)
                ? skema.primary
                : skema.surfaceContainerLow),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(sudutTombol)),
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: WidgetStateColor.resolveWith((status) =>
              status.contains(WidgetState.selected)
                  ? skema.onPrimary
                  : skema.onSurface),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        inactiveTrackColor: skema.outlineVariant,
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: skema.surface,
        elevation: 0,
        selectedItemColor: skema.onSurface,
        unselectedItemColor: skema.onSurfaceVariant,
        selectedLabelStyle:
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
      ),
      dividerTheme: DividerThemeData(color: skema.outlineVariant, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: skema.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: bentukTombol,
      ),
    );
  }
}
