import 'package:flutter/foundation.dart';

import '../models/aturan_otomasi.dart';
import '../storage/aturan_dao.dart';

/// State fitur Otomasi: set point suhu dan saklar otomasi per ruangan.
///
/// Kegunaan: dibaca halaman Otomasi (slider dan switch), dasbor
/// (menampilkan set point), dan MonitorState (menilai kapan pendingin
/// dinyalakan). Setiap perubahan ditulis ke SQLite melalui [AturanDao]
/// bila penyimpanan diberikan.
class OtomasiState extends ChangeNotifier {
  /// [penyimpanan] boleh kosong; tanpa penyimpanan data hanya di memori.
  OtomasiState({List<AturanOtomasi> awal = const [], this._penyimpanan})
      : _items = [...awal];

  /// Membuat state berisi aturan yang tersimpan di SQLite, dipanggil di
  /// main() agar set point terakhir langsung dipakai simulasi.
  static Future<OtomasiState> muat(AturanDao penyimpanan) async =>
      OtomasiState(awal: await penyimpanan.semua(), penyimpanan: penyimpanan);

  final List<AturanOtomasi> _items;

  /// DAO untuk menulis perubahan ke SQLite; null berarti hanya di memori.
  final AturanDao? _penyimpanan;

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
  /// satu ruangan hanya boleh memiliki satu set point. Pemeriksaan ini
  /// dilakukan sebelum menulis ke SQLite, jadi kolom UNIQUE di database
  /// tidak sampai melempar error.
  Future<bool> tambah(AturanOtomasi aturan) async {
    if (aturanUntuk(aturan.lokasi) != null) return false;
    final rapi = aturan.copyWith(setPoint: rapikanSetPoint(aturan.setPoint));
    _items.add(rapi);
    notifyListeners();
    await _penyimpanan?.tambah(rapi);
    return true;
  }

  /// Mengganti aturan yang id-nya sama. Mengembalikan false bila lokasi
  /// baru sudah dipakai aturan lain.
  Future<bool> ubah(AturanOtomasi aturan) async {
    final i = _items.indexWhere((a) => a.id == aturan.id);
    if (i < 0) return false;
    final lain = aturanUntuk(aturan.lokasi);
    if (lain != null && lain.id != aturan.id) return false;
    final rapi = aturan.copyWith(setPoint: rapikanSetPoint(aturan.setPoint));
    _items[i] = rapi;
    notifyListeners();
    await _penyimpanan?.ubah(rapi);
    return true;
  }

  /// Menghapus aturan dari memori dan dari SQLite.
  Future<void> hapus(String id) async {
    _items.removeWhere((a) => a.id == id);
    notifyListeners();
    await _penyimpanan?.hapus(id);
  }

  /// Membaca ulang seluruh aturan dari SQLite (Tahap 4).
  ///
  /// Kegunaan: set point yang diubah dari HP lain atau dari Firebase
  /// Console langsung terpakai oleh otomasi di HP ini.
  Future<void> muatUlang() async {
    final penyimpanan = _penyimpanan;
    if (penyimpanan == null) return;
    final data = await penyimpanan.semua();
    _items
      ..clear()
      ..addAll(data);
    notifyListeners();
  }

  /// Dipanggil saat slider set point digeser; penyimpanannya ditangani
  /// oleh [ubah].
  Future<void> setSetPoint(String id, double nilai) async {
    final a = cari(id);
    if (a == null) return;
    final rapi = rapikanSetPoint(nilai);
    // Nilai sama: tidak perlu membangun ulang tampilan atau menyimpan.
    if (a.setPoint == rapi) return;
    await ubah(a.copyWith(setPoint: rapi));
  }

  /// Dipanggil saat switch otomasi ditekan.
  Future<void> setAktif(String id, bool aktif) async {
    final a = cari(id);
    if (a == null || a.aktif == aktif) return;
    await ubah(a.copyWith(aktif: aktif));
  }

  /// Membatasi set point ke rentang yang diizinkan dan membulatkannya ke
  /// kelipatan 0,5 °C, sesuai langkah slider.
  static double rapikanSetPoint(double nilai) {
    final batas =
        nilai.clamp(AturanOtomasi.setPointMin, AturanOtomasi.setPointMaks);
    return (batas * 2).roundToDouble() / 2;
  }
}
