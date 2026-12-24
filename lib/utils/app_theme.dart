import 'package:flutter/material.dart';

/// Tema aplikasi terang dan gelap dari palet SmartRoom.
///
/// Kegunaan: semua halaman memakai warna yang sama sehingga tampilan
/// konsisten, dan mode gelap cukup diganti lewat SettingsState.
/// Halaman tidak menulis warna langsung, tetapi memakai colorScheme.
class AppTheme {
  AppTheme._();

  /// Palet SmartRoom: merah marun, marun gelap, hijau sage, dan krem.
  static const Color merahMarun = Color(0xFF6D0808);
  static const Color marunGelap = Color(0xFF2D0000);
  static const Color hijauSage = Color(0xFF757D6F);
  static const Color krem = Color(0xFFEEEAD7);

  static ThemeData terang() => _buat(_skemaTerang());

  static ThemeData gelap() => _buat(_skemaGelap());

  /// Latar krem, aksen merah marun, teks marun gelap. Warna turunan
  /// (sage tua untuk teks sekunder) dipilih agar kontras teks minimal 4,5:1.
  static ColorScheme _skemaTerang() => ColorScheme.fromSeed(
        seedColor: merahMarun,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: merahMarun,
        onPrimary: krem,
        primaryContainer: const Color(0xFFF1D5CF),
        onPrimaryContainer: marunGelap,
        secondary: hijauSage,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFD6DBCE),
        onSecondaryContainer: const Color(0xFF2A3025),
        tertiary: marunGelap,
        onTertiary: krem,
        surface: krem,
        onSurface: marunGelap,
        onSurfaceVariant: const Color(0xFF4E5348),
        surfaceContainerLowest: const Color(0xFFFBF9F1),
        surfaceContainerLow: const Color(0xFFF6F3E7),
        surfaceContainer: const Color(0xFFE7E2CC),
        surfaceContainerHigh: const Color(0xFFE1DBC3),
        surfaceContainerHighest: const Color(0xFFDAD4BA),
        outline: const Color(0xFF5F665A),
        outlineVariant: const Color(0xFFCFCAB4),
        inverseSurface: marunGelap,
        onInverseSurface: krem,
        inversePrimary: const Color(0xFFF2B8AE),
        surfaceTint: Colors.transparent,
      );

  /// Latar marun gelap, teks krem. Merah marun terlalu gelap untuk tombol
  /// di atas latar gelap, jadi warna utama memakai merah muda pucat.
  static ColorScheme _skemaGelap() => ColorScheme.fromSeed(
        seedColor: merahMarun,
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: const Color(0xFFF2B8AE),
        onPrimary: marunGelap,
        primaryContainer: merahMarun,
        onPrimaryContainer: krem,
        secondary: const Color(0xFFBCC4B4),
        onSecondary: const Color(0xFF2A3025),
        secondaryContainer: const Color(0xFF5B6356),
        onSecondaryContainer: krem,
        tertiary: krem,
        onTertiary: marunGelap,
        surface: marunGelap,
        onSurface: krem,
        onSurfaceVariant: const Color(0xFFD3CDB7),
        surfaceContainerLowest: const Color(0xFF220000),
        surfaceContainerLow: const Color(0xFF3A0606),
        surfaceContainer: const Color(0xFF440C0B),
        surfaceContainerHigh: const Color(0xFF501513),
        surfaceContainerHighest: const Color(0xFF5C1F1C),
        outline: const Color(0xFFA3A898),
        outlineVariant: const Color(0xFF5E3A36),
        inverseSurface: krem,
        onInverseSurface: marunGelap,
        inversePrimary: merahMarun,
        surfaceTint: Colors.transparent,
      );

  static ThemeData _buat(ColorScheme skema) {
    return ThemeData(
      colorScheme: skema,
      useMaterial3: true,
      scaffoldBackgroundColor: skema.surface,
      // Bilah atas selalu merah marun seperti warna utama palet.
      appBarTheme: const AppBarTheme(
        backgroundColor: merahMarun,
        foregroundColor: krem,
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
