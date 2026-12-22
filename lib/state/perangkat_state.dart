import 'package:flutter/foundation.dart';

import '../models/perangkat.dart';

/// State fitur Perangkat: daftar sensor dan pendingin di semua ruangan.
///
/// Kegunaan: sumber data tunggal untuk dasbor, daftar perangkat, dan
/// halaman detail. Setiap perubahan memanggil notifyListeners() sehingga
/// semua halaman yang mendengarkan ikut diperbarui.
///
/// Tahap 1: data di memori. Tahap 2: disimpan ke SQLite.
/// Tahap 4: disinkronkan dengan Firestore secara realtime.
class PerangkatState extends ChangeNotifier {
  PerangkatState({List<Perangkat> awal = const []}) : _items = [...awal];

  final List<Perangkat> _items;

  /// Lokasi yang sedang difilter di halaman Perangkat (null = semua).
  String? _filterLokasi;

  /// Semua perangkat, diurutkan per lokasi lalu sensor lebih dulu.
  List<Perangkat> get semua {
    final hasil = [..._items]..sort((a, b) {
        final lokasi = a.lokasi.compareTo(b.lokasi);
        if (lokasi != 0) return lokasi;
        final jenis = a.jenis.index.compareTo(b.jenis.index);
        if (jenis != 0) return jenis;
        return a.nama.compareTo(b.nama);
      });
    return List.unmodifiable(hasil);
  }

  /// Nama ruangan yang dipakai perangkat, terurut abjad.
  List<String> get daftarLokasi {
    final lokasi = _items.map((p) => p.lokasi).toSet().toList()..sort();
    return List.unmodifiable(lokasi);
  }

  String? get filterLokasi => _filterLokasi;

  /// Perangkat yang tampil sesuai filter lokasi.
  List<Perangkat> get tampil {
    final f = _filterLokasi;
    if (f == null) return semua;
    return List.unmodifiable(semua.where((p) => p.lokasi == f));
  }

  int get jumlah => _items.length;

  /// Jumlah perangkat yang online atau menyala.
  int get jumlahAktif => _items.where((p) => p.aktif).length;

  Perangkat? cari(String id) {
    for (final p in _items) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Perangkat> sensorDi(String lokasi) => List.unmodifiable(
      _items.where((p) => p.lokasi == lokasi && p.isSensor));

  List<Perangkat> pendinginDi(String lokasi) => List.unmodifiable(
      _items.where((p) => p.lokasi == lokasi && !p.isSensor));

  /// True bila ada pendingin yang menyala di [lokasi].
  bool pendinginMenyala(String lokasi) =>
      pendinginDi(lokasi).any((p) => p.aktif);

  /// Suhu ruangan = rata-rata sensor yang online di [lokasi].
  ///
  /// Null bila ruangan tidak punya sensor online, sehingga dasbor dapat
  /// menampilkan tanda "-" alih-alih angka yang salah.
  double? suhuRuangan(String lokasi) {
    final sensor = sensorDi(lokasi).where((p) => p.aktif).toList();
    if (sensor.isEmpty) return null;
    final total = sensor.fold<double>(0, (s, p) => s + p.nilaiTerakhir);
    return total / sensor.length;
  }

  void setFilterLokasi(String? lokasi) {
    if (_filterLokasi == lokasi) return;
    _filterLokasi = lokasi;
    notifyListeners();
  }

  void tambah(Perangkat perangkat) {
    _items.add(perangkat);
    notifyListeners();
  }

  void ubah(Perangkat perangkat) {
    final i = _items.indexWhere((p) => p.id == perangkat.id);
    if (i < 0) return;
    _items[i] = perangkat;
    _resetFilterBilaKosong();
    notifyListeners();
  }

  void hapus(String id) {
    _items.removeWhere((p) => p.id == id);
    _resetFilterBilaKosong();
    notifyListeners();
  }

  /// Menyalakan/mematikan pendingin atau membuat sensor online/offline.
  void toggleAktif(String id, {DateTime? waktu}) {
    final p = cari(id);
    if (p == null) return;
    ubah(p.copyWith(aktif: !p.aktif, diperbarui: waktu ?? DateTime.now()));
  }

  /// Memperbarui nilai banyak sensor sekaligus (dipakai simulator).
  ///
  /// Hanya satu kali notifyListeners() untuk semua sensor, sehingga
  /// tampilan dibangun ulang sekali per langkah simulasi.
  void perbaruiNilai(Map<String, double> nilaiBaru, DateTime waktu) {
    if (nilaiBaru.isEmpty) return;
    for (var i = 0; i < _items.length; i++) {
      final nilai = nilaiBaru[_items[i].id];
      if (nilai != null) {
        _items[i] =
            _items[i].copyWith(nilaiTerakhir: nilai, diperbarui: waktu);
      }
    }
    notifyListeners();
  }

  /// Menyalakan atau mematikan semua pendingin di [lokasi] (dipakai
  /// aturan otomasi).
  void setPendingin(String lokasi, bool menyala, DateTime waktu) {
    var berubah = false;
    for (var i = 0; i < _items.length; i++) {
      final p = _items[i];
      if (p.lokasi == lokasi && !p.isSensor && p.aktif != menyala) {
        _items[i] = p.copyWith(aktif: menyala, diperbarui: waktu);
        berubah = true;
      }
    }
    if (berubah) notifyListeners();
  }

  /// Kembali ke "Semua" bila lokasi yang difilter tidak lagi dipakai,
  /// agar daftar tidak kosong tanpa chip terpilih.
  void _resetFilterBilaKosong() {
    if (_filterLokasi != null && !daftarLokasi.contains(_filterLokasi)) {
      _filterLokasi = null;
    }
  }
}
