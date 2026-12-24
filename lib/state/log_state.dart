import 'package:flutter/foundation.dart';

import '../models/log_kejadian.dart';
import '../storage/log_dao.dart';

/// State fitur Log: riwayat kejadian di semua ruangan.
///
/// Kegunaan: MonitorState menambah log saat suhu melampaui set point
/// atau pendingin berubah status; halaman Log dan dasbor menampilkannya.
/// Setiap log juga ditulis ke SQLite melalui [LogDao] bila penyimpanan
/// diberikan, sehingga riwayat tetap ada setelah aplikasi ditutup.
class LogState extends ChangeNotifier {
  /// [penyimpanan] boleh kosong; tanpa penyimpanan log hanya di memori.
  LogState({List<LogKejadian> awal = const [], this._penyimpanan})
      : _items = [...awal] {
    _urutkan();
  }

  /// Membuat state berisi log terbaru yang tersimpan di SQLite.
  static Future<LogState> muat(LogDao penyimpanan) async => LogState(
        awal: await penyimpanan.semua(batas: batasJumlah),
        penyimpanan: penyimpanan,
      );

  /// Batas log yang disimpan (di memori dan di SQLite) agar aplikasi tetap
  /// ringan bila simulasi berjalan lama. Log tertua dibuang lebih dulu.
  static const int batasJumlah = 200;

  final List<LogKejadian> _items;

  /// DAO untuk menulis log ke SQLite; null berarti hanya di memori.
  final LogDao? _penyimpanan;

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

  /// Menambah log di memori lalu menyimpannya; SQLite juga membuang log
  /// tertua di luar [batasJumlah].
  Future<void> tambah(LogKejadian log) async {
    _items.insert(0, log);
    _urutkan();
    if (_items.length > batasJumlah) {
      _items.removeRange(batasJumlah, _items.length);
    }
    notifyListeners();
    await _penyimpanan?.tambah(log, batas: batasJumlah);
  }

  /// Menandai log [id] sudah dilaporkan ke server (Tahap 3), sehingga
  /// tombol "Kirim laporan" berganti menjadi tanda terkirim.
  Future<void> tandaiTerkirim(String id) async {
    final i = _items.indexWhere((l) => l.id == id);
    if (i < 0 || _items[i].terkirim) return;
    _items[i] = _items[i].sudahTerkirim();
    notifyListeners();
    await _penyimpanan?.tandaiTerkirim(id);
  }

  /// Membaca ulang log terbaru dari SQLite (Tahap 4, setelah sinkron).
  Future<void> muatUlang() async {
    final penyimpanan = _penyimpanan;
    if (penyimpanan == null) return;
    final data = await penyimpanan.semua(batas: batasJumlah);
    _items
      ..clear()
      ..addAll(data);
    _urutkan();
    notifyListeners();
  }

  /// Menghapus seluruh log (tombol "Hapus semua" di halaman Log).
  Future<void> hapusSemua() async {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
    await _penyimpanan?.hapusSemua();
  }

  /// Urutan terbaru di atas. Sort di Dart stabil, jadi log dengan waktu
  /// sama tetap pada urutan masuknya.
  void _urutkan() => _items.sort((a, b) => b.waktu.compareTo(a.waktu));
}
