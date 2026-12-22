import 'package:flutter/foundation.dart';

import '../models/log_kejadian.dart';

/// State fitur Log: riwayat kejadian di semua ruangan.
///
/// Kegunaan: MonitorState menambah log saat suhu melampaui set point
/// atau pendingin berubah status; halaman Log dan dasbor menampilkannya.
class LogState extends ChangeNotifier {
  LogState({List<LogKejadian> awal = const []}) : _items = [...awal] {
    _urutkan();
  }

  /// Batas log yang disimpan di memori agar aplikasi tetap ringan bila
  /// simulasi berjalan lama. Log tertua dibuang lebih dulu.
  static const int batasJumlah = 200;

  final List<LogKejadian> _items;

  /// Filter jenis di halaman Log (null = semua jenis).
  JenisLog? _filter;

  /// Semua log, yang terbaru di atas.
  List<LogKejadian> get semua => List.unmodifiable(_items);

  JenisLog? get filter => _filter;

  /// Log yang tampil sesuai filter.
  List<LogKejadian> get tampil {
    final f = _filter;
    if (f == null) return semua;
    return List.unmodifiable(_items.where((l) => l.jenis == f));
  }

  int get jumlah => _items.length;

  /// Jumlah kejadian suhu tinggi, ditampilkan di ringkasan dasbor.
  int get jumlahSuhuTinggi =>
      _items.where((l) => l.jenis == JenisLog.suhuTinggi).length;

  /// [n] log terbaru untuk dasbor.
  List<LogKejadian> terbaru(int n) => List.unmodifiable(_items.take(n));

  void setFilter(JenisLog? jenis) {
    if (_filter == jenis) return;
    _filter = jenis;
    notifyListeners();
  }

  void tambah(LogKejadian log) {
    _items.insert(0, log);
    _urutkan();
    if (_items.length > batasJumlah) {
      _items.removeRange(batasJumlah, _items.length);
    }
    notifyListeners();
  }

  /// Menghapus seluruh log (tombol "Hapus semua" di halaman Log).
  void hapusSemua() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }

  /// Urutan terbaru di atas. Sort di Dart stabil, jadi log dengan waktu
  /// sama tetap pada urutan masuknya.
  void _urutkan() => _items.sort((a, b) => b.waktu.compareTo(a.waktu));
}
