import 'package:flutter/foundation.dart';

import '../models/perangkat.dart';
import '../storage/perangkat_dao.dart';

/// State fitur Perangkat: daftar sensor dan pendingin di semua ruangan.
///
/// Kegunaan: sumber data tunggal untuk dasbor, daftar perangkat, dan
/// halaman detail. Setiap perubahan memanggil notifyListeners() sehingga
/// semua halaman yang mendengarkan ikut diperbarui.
///
/// Data di memori untuk tampilan; setiap perubahan juga ditulis ke SQLite
/// melalui [PerangkatDao] bila penyimpanan diberikan (Tahap 2).
/// Tahap 4: disinkronkan dengan Firestore secara realtime.
class PerangkatState extends ChangeNotifier {
  /// [penyimpanan] boleh kosong; tanpa penyimpanan (misalnya pada widget
  /// test) data hanya hidup di memori.
  PerangkatState({List<Perangkat> awal = const [], this._penyimpanan})
      : _items = [...awal];

  /// Membuat state berisi perangkat yang tersimpan di SQLite.
  ///
  /// Kegunaan: dipanggil di main() agar dasbor langsung menampilkan
  /// perangkat dan nilai terakhirnya sejak tampilan pertama. Berupa fungsi
  /// static karena konstruktor tidak dapat memakai await.
  static Future<PerangkatState> muat(PerangkatDao penyimpanan) async =>
      PerangkatState(
        awal: await penyimpanan.semua(),
        penyimpanan: penyimpanan,
      );

  /// Salinan isi tabel di memori; inilah yang dibaca oleh halaman.
  final List<Perangkat> _items;

  /// DAO untuk menulis perubahan ke SQLite; null berarti hanya di memori.
  final PerangkatDao? _penyimpanan;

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

  /// Menambah perangkat: ubah memori, perbarui tampilan, lalu simpan ke
  /// SQLite. Urutan ini membuat tampilan tidak menunggu proses simpan.
  Future<void> tambah(Perangkat perangkat) async {
    _items.add(perangkat);
    notifyListeners();
    // Tanda ?. berarti baris ini dilewati bila penyimpanan null.
    await _penyimpanan?.tambah(perangkat);
  }

  /// Mengganti perangkat yang id-nya sama; diabaikan bila tidak ada.
  Future<void> ubah(Perangkat perangkat) async {
    final i = _items.indexWhere((p) => p.id == perangkat.id);
    if (i < 0) return;
    _items[i] = perangkat;
    _resetFilterBilaKosong();
    notifyListeners();
    await _penyimpanan?.ubah(perangkat);
  }

  /// Menghapus perangkat dari memori dan dari SQLite.
  Future<void> hapus(String id) async {
    _items.removeWhere((p) => p.id == id);
    _resetFilterBilaKosong();
    notifyListeners();
    await _penyimpanan?.hapus(id);
  }

  /// Menyalakan/mematikan pendingin atau membuat sensor online/offline;
  /// penyimpanannya ditangani oleh [ubah].
  Future<void> toggleAktif(String id, {DateTime? waktu}) async {
    final p = cari(id);
    if (p == null) return;
    await ubah(
        p.copyWith(aktif: !p.aktif, diperbarui: waktu ?? DateTime.now()));
  }

  /// Memperbarui nilai banyak sensor sekaligus (dipakai simulator).
  ///
  /// Hanya satu kali notifyListeners() dan satu batch SQLite untuk semua
  /// sensor, sehingga tampilan dibangun ulang sekali per langkah simulasi.
  Future<void> perbaruiNilai(
      Map<String, double> nilaiBaru, DateTime waktu) async {
    if (nilaiBaru.isEmpty) return;
    final berubah = <Perangkat>[];
    for (var i = 0; i < _items.length; i++) {
      final nilai = nilaiBaru[_items[i].id];
      if (nilai != null) {
        _items[i] =
            _items[i].copyWith(nilaiTerakhir: nilai, diperbarui: waktu);
        berubah.add(_items[i]);
      }
    }
    notifyListeners();
    await _penyimpanan?.ubahBanyak(berubah);
  }

  /// Menyalakan atau mematikan semua pendingin di [lokasi] (dipakai
  /// aturan otomasi).
  Future<void> setPendingin(String lokasi, bool menyala, DateTime waktu) async {
    final berubah = <Perangkat>[];
    for (var i = 0; i < _items.length; i++) {
      final p = _items[i];
      if (p.lokasi == lokasi && !p.isSensor && p.aktif != menyala) {
        _items[i] = p.copyWith(aktif: menyala, diperbarui: waktu);
        berubah.add(_items[i]);
      }
    }
    if (berubah.isEmpty) return;
    notifyListeners();
    await _penyimpanan?.ubahBanyak(berubah);
  }

  /// Membaca ulang seluruh perangkat dari SQLite (Tahap 4).
  ///
  /// Kegunaan: dipanggil SinkronService setelah data dari Firestore
  /// (misalnya diubah dari HP lain) ditulis ke SQLite.
  Future<void> muatUlang() async {
    final penyimpanan = _penyimpanan;
    if (penyimpanan == null) return;
    final data = await penyimpanan.semua();
    _items
      ..clear()
      ..addAll(data);
    _resetFilterBilaKosong();
    notifyListeners();
  }

  /// Kembali ke "Semua" bila lokasi yang difilter tidak lagi dipakai,
  /// agar daftar tidak kosong tanpa chip terpilih.
  void _resetFilterBilaKosong() {
    if (_filterLokasi != null && !daftarLokasi.contains(_filterLokasi)) {
      _filterLokasi = null;
    }
  }
}
