import 'package:flutter/material.dart';

import '../storage/preferensi_storage.dart';

/// Preferensi tampilan dan simulasi.
///
/// Kegunaan: mode gelap dibaca MaterialApp, sedangkan interval simulasi
/// dibaca halaman Pengaturan dan MonitorState. Setiap perubahan langsung
/// ditampilkan (notifyListeners) lalu disimpan ke shared_preferences
/// melalui [PreferensiStorage]. Tanpa penyimpanan (misalnya pada test),
/// nilai hanya hidup di memori.
class SettingsState extends ChangeNotifier {
  /// [penyimpanan] boleh kosong; tanpa penyimpanan nilai tidak disimpan
  /// ke perangkat.
  SettingsState({
    this._modeGelap = false,
    this._intervalDetik = 3,
    this._penyimpanan,
  });

  /// Membuat state dengan nilai yang sudah tersimpan di perangkat.
  ///
  /// Kegunaan: dipanggil di main() agar tema dan interval simulasi sudah
  /// benar sejak tampilan pertama.
  static Future<SettingsState> muat(PreferensiStorage penyimpanan) async {
    final interval = await penyimpanan.bacaIntervalSimulasi();
    return SettingsState(
      modeGelap: await penyimpanan.bacaModeGelap(),
      // Nilai tersimpan yang tidak ada di pilihan (misalnya dari versi
      // lama aplikasi) diganti nilai bawaan 3 detik.
      intervalDetik:
          pilihanInterval.contains(interval) ? interval! : pilihanInterval.first,
      penyimpanan: penyimpanan,
    );
  }

  /// Pilihan interval simulasi yang ditawarkan di halaman Pengaturan.
  static const List<int> pilihanInterval = [3, 5, 10];

  bool _modeGelap;
  int _intervalDetik;
  final PreferensiStorage? _penyimpanan;

  bool get modeGelap => _modeGelap;

  /// Nilai yang dipakai MaterialApp untuk memilih tema.
  ThemeMode get themeMode => _modeGelap ? ThemeMode.dark : ThemeMode.light;

  /// Jarak waktu antar pembacaan sensor simulasi, dalam detik.
  int get intervalDetik => _intervalDetik;

  /// Mengganti tema lalu menyimpannya ke perangkat.
  Future<void> setModeGelap(bool nilai) async {
    // Nilai sama: tidak perlu membangun ulang tampilan atau menyimpan.
    if (_modeGelap == nilai) return;
    _modeGelap = nilai;
    notifyListeners();
    await _penyimpanan?.simpanModeGelap(nilai);
  }

  /// Mengganti interval simulasi lalu menyimpannya ke perangkat.
  Future<void> setIntervalDetik(int detik) async {
    if (_intervalDetik == detik) return;
    _intervalDetik = detik;
    notifyListeners();
    await _penyimpanan?.simpanIntervalSimulasi(detik);
  }
}
