import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan preferensi kecil memakai shared_preferences.
///
/// Kegunaan: menyimpan pengaturan sederhana berbentuk kunci dan nilai.
/// Data yang banyak dan berbentuk tabel (perangkat, aturan, log) disimpan
/// di SQLite, bukan di sini.
///
/// Kunci mengikuti rancangan di docs/PROPOSAL.md bagian 6.3.
class PreferensiStorage {
  /// [prefs] boleh dikosongkan; dapat diisi object lain saat pengujian.
  PreferensiStorage([SharedPreferencesAsync? prefs])
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  /// Nama kunci ditulis sebagai konstanta agar kunci saat menyimpan dan
  /// membaca selalu sama.
  static const String kunciModeGelap = 'mode_gelap';
  static const String kunciIntervalSimulasi = 'interval_simulasi';
  static const String kunciUidDataLokal = 'uid_data_lokal';

  /// Mode gelap; bawaan false (tema terang) bila belum pernah diatur.
  Future<bool> bacaModeGelap() async =>
      await _prefs.getBool(kunciModeGelap) ?? false;

  /// Menyimpan pilihan tema dari switch di halaman Pengaturan.
  Future<void> simpanModeGelap(bool nilai) =>
      _prefs.setBool(kunciModeGelap, nilai);

  /// Interval simulasi sensor dalam detik; null bila belum pernah diatur.
  Future<int?> bacaIntervalSimulasi() => _prefs.getInt(kunciIntervalSimulasi);

  /// Menyimpan interval yang dipilih di halaman Pengaturan.
  Future<void> simpanIntervalSimulasi(int detik) =>
      _prefs.setInt(kunciIntervalSimulasi, detik);

  /// Uid akun pemilik data di SQLite (Tahap 4); null bila data lokal
  /// belum milik akun mana pun (baru dipasang atau sesudah keluar).
  ///
  /// Kegunaan: mencegah data akun A terkirim ke cloud akun B saat dua
  /// akun bergantian memakai HP yang sama.
  Future<String?> bacaUidDataLokal() => _prefs.getString(kunciUidDataLokal);

  Future<void> simpanUidDataLokal(String? uid) => uid == null
      ? _prefs.remove(kunciUidDataLokal)
      : _prefs.setString(kunciUidDataLokal, uid);
}
