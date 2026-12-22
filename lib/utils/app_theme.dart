import 'package:flutter/material.dart';

/// Tema aplikasi terang dan gelap dari satu warna dasar.
///
/// Kegunaan: semua halaman memakai warna yang sama sehingga tampilan
/// konsisten, dan mode gelap cukup diganti lewat SettingsState.
class AppTheme {
  AppTheme._();

  /// Warna dasar: teal, kesan sejuk untuk aplikasi pendingin ruangan.
  static const Color _warnaDasar = Colors.teal;

  static ThemeData terang() => _buat(Brightness.light);

  static ThemeData gelap() => _buat(Brightness.dark);

  static ThemeData _buat(Brightness kecerahan) {
    final skema = ColorScheme.fromSeed(
      seedColor: _warnaDasar,
      brightness: kecerahan,
    );
    return ThemeData(
      colorScheme: skema,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: skema.primaryContainer,
        foregroundColor: skema.onPrimaryContainer,
      ),
      cardTheme: const CardThemeData(
        margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}
