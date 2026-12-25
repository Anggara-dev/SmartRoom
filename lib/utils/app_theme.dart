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

  static ThemeData terang() {
    final skema = _skemaTerang();
    return _buat(skema, latarBilah: hitam, teksBilah: abuMuda);
  }

  static ThemeData gelap() {
    final skema = _skemaGelap();
    return _buat(skema,
        latarBilah: skema.surfaceContainerLow, teksBilah: abuMuda);
  }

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
        inverseSurface: abuMuda,
        onInverseSurface: hitam,
        inversePrimary: hitam,
        surfaceTint: Colors.transparent,
      );

  static ThemeData _buat(
    ColorScheme skema, {
    required Color latarBilah,
    required Color teksBilah,
  }) {
    return ThemeData(
      colorScheme: skema,
      useMaterial3: true,
      scaffoldBackgroundColor: skema.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: latarBilah,
        foregroundColor: teksBilah,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: skema.primary,
        foregroundColor: skema.onPrimary,
      ),
      cardTheme: const CardThemeData(
        margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}
