import 'package:flutter/material.dart';

/// Preferensi tampilan dan simulasi.
///
/// Kegunaan: mode gelap dibaca MaterialApp, sedangkan interval simulasi
/// dibaca halaman Pengaturan dan MonitorState.
/// Tahap 2: kedua nilai disimpan ke shared_preferences.
class SettingsState extends ChangeNotifier {
  SettingsState({this._modeGelap = false, this._intervalDetik = 3});

  /// Pilihan interval simulasi yang ditawarkan di halaman Pengaturan.
  static const List<int> pilihanInterval = [3, 5, 10];

  bool _modeGelap;
  int _intervalDetik;

  bool get modeGelap => _modeGelap;

  /// Nilai yang dipakai MaterialApp untuk memilih tema.
  ThemeMode get themeMode => _modeGelap ? ThemeMode.dark : ThemeMode.light;

  /// Jarak waktu antar pembacaan sensor simulasi, dalam detik.
  int get intervalDetik => _intervalDetik;

  void setModeGelap(bool nilai) {
    if (_modeGelap == nilai) return;
    _modeGelap = nilai;
    notifyListeners();
  }

  void setIntervalDetik(int detik) {
    if (_intervalDetik == detik) return;
    _intervalDetik = detik;
    notifyListeners();
  }
}
