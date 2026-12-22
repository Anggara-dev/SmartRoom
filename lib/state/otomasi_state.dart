import 'package:flutter/foundation.dart';

import '../models/aturan_otomasi.dart';

/// State fitur Otomasi: set point suhu dan saklar otomasi per ruangan.
///
/// Kegunaan: dibaca halaman Otomasi (slider dan switch), dasbor
/// (menampilkan set point), dan MonitorState (menilai kapan pendingin
/// dinyalakan).
class OtomasiState extends ChangeNotifier {
  OtomasiState({List<AturanOtomasi> awal = const []}) : _items = [...awal];

  final List<AturanOtomasi> _items;

  /// Semua aturan terurut nama lokasi.
  List<AturanOtomasi> get semua {
    final hasil = [..._items]..sort((a, b) => a.lokasi.compareTo(b.lokasi));
    return List.unmodifiable(hasil);
  }

  int get jumlahAktif => _items.where((a) => a.aktif).length;

  /// Aturan untuk [lokasi], atau null bila ruangan belum diatur.
  AturanOtomasi? aturanUntuk(String lokasi) {
    for (final a in _items) {
      if (a.lokasi == lokasi) return a;
    }
    return null;
  }

  AturanOtomasi? cari(String id) {
    for (final a in _items) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Menambah aturan baru.
  ///
  /// Mengembalikan false bila lokasi tersebut sudah punya aturan, karena
  /// satu ruangan hanya boleh memiliki satu set point.
  bool tambah(AturanOtomasi aturan) {
    if (aturanUntuk(aturan.lokasi) != null) return false;
    _items.add(aturan.copyWith(setPoint: rapikanSetPoint(aturan.setPoint)));
    notifyListeners();
    return true;
  }

  /// Mengganti aturan yang id-nya sama. Mengembalikan false bila lokasi
  /// baru sudah dipakai aturan lain.
  bool ubah(AturanOtomasi aturan) {
    final i = _items.indexWhere((a) => a.id == aturan.id);
    if (i < 0) return false;
    final lain = aturanUntuk(aturan.lokasi);
    if (lain != null && lain.id != aturan.id) return false;
    _items[i] = aturan.copyWith(setPoint: rapikanSetPoint(aturan.setPoint));
    notifyListeners();
    return true;
  }

  void hapus(String id) {
    _items.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  /// Dipanggil saat slider set point digeser.
  void setSetPoint(String id, double nilai) {
    final a = cari(id);
    if (a == null) return;
    final rapi = rapikanSetPoint(nilai);
    if (a.setPoint == rapi) return;
    ubah(a.copyWith(setPoint: rapi));
  }

  /// Dipanggil saat switch otomasi ditekan.
  void setAktif(String id, bool aktif) {
    final a = cari(id);
    if (a == null || a.aktif == aktif) return;
    ubah(a.copyWith(aktif: aktif));
  }

  /// Membatasi set point ke rentang yang diizinkan dan membulatkannya ke
  /// kelipatan 0,5 °C, sesuai langkah slider.
  static double rapikanSetPoint(double nilai) {
    final batas =
        nilai.clamp(AturanOtomasi.setPointMin, AturanOtomasi.setPointMaks);
    return (batas * 2).roundToDouble() / 2;
  }
}
