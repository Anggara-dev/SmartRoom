import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Status kolom `sinkron` di tabel perangkat, aturan_otomasi, dan
/// log_kejadian (Tahap 4).
abstract final class StatusSinkron {
  /// Baris baru atau berubah dan belum ada di Firestore. DAO Tahap 2
  /// selalu menulis 0 setiap kali baris diubah.
  static const int berubah = 0;

  /// Baris sudah sama dengan dokumen di Firestore.
  static const int tersimpan = 1;

  /// Baris sedang dikirim. Bila baris diubah lagi selama pengiriman, DAO
  /// mengembalikannya ke 0, sehingga perubahan terbaru tidak terlewat.
  static const int dikirim = 2;
}

/// Operasi SQLite untuk sinkronisasi offline-first dengan Firestore.
///
/// Kegunaan: SinkronService tidak menulis SQL sendiri. Semua query tetap
/// memakai parameter `?` + whereArgs (parameterized query).
class SinkronDao {
  SinkronDao(this._db);

  final DatabaseExecutor _db;

  /// Tabel berisi dokumen Firestore yang harus dihapus saat online.
  static const String tabelHapus = 'hapus_tertunda';

  /// Pasangan nama koleksi Firestore dan nama tabel SQLite.
  static const Map<String, String> tabelKoleksi = {
    'perangkat': 'perangkat',
    'aturan': 'aturan_otomasi',
    'log': 'log_kejadian',
  };

  /// Id khusus di [tabelHapus]: hapus seluruh dokumen di koleksi itu
  /// (dipakai tombol "Hapus semua log").
  static const String semuaDokumen = '*';

  /// Menandai baris yang belum tersimpan sebagai "sedang dikirim", lalu
  /// mengembalikannya.
  Future<List<Map<String, Object?>>> ambilUntukDikirim(String tabel) async {
    await _db.update(tabel, {'sinkron': StatusSinkron.dikirim},
        where: 'sinkron = ?', whereArgs: [StatusSinkron.berubah]);
    return _db.query(tabel,
        where: 'sinkron = ?', whereArgs: [StatusSinkron.dikirim]);
  }

  /// Setelah Firestore menerima data: baris "sedang dikirim" menjadi
  /// tersimpan (bila [berhasil]) atau kembali "berubah" agar dicoba lagi.
  Future<void> selesaiDikirim(String tabel, {required bool berhasil}) async {
    await _db.update(
      tabel,
      {
        'sinkron':
            berhasil ? StatusSinkron.tersimpan : StatusSinkron.berubah,
      },
      where: 'sinkron = ?',
      whereArgs: [StatusSinkron.dikirim],
    );
  }

  /// Mencatat dokumen yang harus dihapus di Firestore.
  Future<void> catatHapus(String koleksi, String id) async {
    await _db.insert(tabelHapus, {'koleksi': koleksi, 'id': id},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Daftar penghapusan yang belum dikirim.
  Future<List<({String koleksi, String id})>> daftarHapus() async {
    final baris = await _db.query(tabelHapus);
    return [
      for (final b in baris)
        (koleksi: b['koleksi'] as String, id: b['id'] as String),
    ];
  }

  Future<void> selesaiHapus(String koleksi, String id) async {
    await _db.delete(tabelHapus,
        where: 'koleksi = ? AND id = ?', whereArgs: [koleksi, id]);
  }

  /// Jumlah perubahan yang belum tersimpan di Firestore.
  Future<int> jumlahTertunda() async {
    var total = 0;
    for (final tabel in tabelKoleksi.values) {
      final hasil = await _db.rawQuery(
          'SELECT COUNT(*) FROM $tabel WHERE sinkron != ?',
          [StatusSinkron.tersimpan]);
      total += Sqflite.firstIntValue(hasil) ?? 0;
    }
    final hapus = await _db.rawQuery('SELECT COUNT(*) FROM $tabelHapus');
    return total + (Sqflite.firstIntValue(hapus) ?? 0);
  }

  /// Menerapkan dokumen dari Firestore ke tabel [tabel] milik [koleksi].
  ///
  /// [baris] berbentuk Map SQLite (hasil `toMap()`). Baris yang masih
  /// punya perubahan lokal (sinkron != 1) atau sedang menunggu dihapus
  /// tidak ditimpa, karena perubahan lokal yang lebih baru harus menang.
  ///
  /// Bila [lengkap] true, [baris] dianggap seluruh isi koleksi di server,
  /// jadi baris lokal yang sudah tersimpan tetapi tidak ada lagi di server
  /// (dihapus dari HP lain atau dari Console) ikut dihapus.
  ///
  /// Mengembalikan jumlah baris yang benar-benar berubah, agar state hanya
  /// dimuat ulang bila perlu.
  Future<int> terapkanDariCloud(
    String koleksi,
    List<Map<String, Object?>> baris, {
    bool lengkap = false,
  }) async {
    final tabel = tabelKoleksi[koleksi]!;
    final hapus = await daftarHapus();
    // Seluruh koleksi sedang menunggu dihapus: data server diabaikan.
    if (hapus.any((h) => h.koleksi == koleksi && h.id == semuaDokumen)) {
      return 0;
    }
    final idDihapus = {
      for (final h in hapus)
        if (h.koleksi == koleksi) h.id,
    };

    final lokal = {
      for (final b in await _db.query(tabel)) b['id'] as String: b,
    };
    final batch = _db.batch();
    var berubah = 0;
    for (final b in baris) {
      final id = b['id'] as String;
      if (idDihapus.contains(id)) continue;
      final lama = lokal[id];
      if (lama != null) {
        if (lama['sinkron'] != StatusSinkron.tersimpan) continue;
        if (_isiSama(lama, b)) continue;
      }
      batch.insert(tabel, {...b, 'sinkron': StatusSinkron.tersimpan},
          conflictAlgorithm: ConflictAlgorithm.replace);
      berubah++;
    }
    if (lengkap) {
      final idServer = {for (final b in baris) b['id']};
      for (final entri in lokal.entries) {
        if (entri.value['sinkron'] == StatusSinkron.tersimpan &&
            !idServer.contains(entri.key)) {
          batch.delete(tabel, where: 'id = ?', whereArgs: [entri.key]);
          berubah++;
        }
      }
    }
    await batch.commit(noResult: true);
    return berubah;
  }

  /// Menghapus seluruh data milik pengguna dari HP (saat keluar akun).
  ///
  /// Tidak mencatat penghapusan, karena data di cloud justru harus tetap
  /// ada untuk dimuat lagi saat masuk berikutnya.
  Future<void> kosongkan() async {
    final batch = _db.batch();
    for (final tabel in tabelKoleksi.values) {
      batch.delete(tabel);
    }
    batch.delete(tabelHapus);
    await batch.commit(noResult: true);
  }

  /// Membandingkan isi dua baris tanpa kolom sinkron.
  static bool _isiSama(Map<String, Object?> a, Map<String, Object?> b) {
    final kiri = {...a}..remove('sinkron');
    final kanan = {...b}..remove('sinkron');
    return mapEquals(kiri, kanan);
  }
}
