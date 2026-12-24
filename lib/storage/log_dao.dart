import 'package:sqflite/sqflite.dart';

import '../models/log_kejadian.dart';
import 'sinkron_dao.dart';

/// Operasi tabel `log_kejadian` dengan parameterized query.
///
/// Kegunaan: menyimpan riwayat kejadian suhu tinggi dan perubahan
/// pendingin agar tetap bisa dilihat setelah aplikasi ditutup.
class LogDao {
  LogDao(this._db);

  final DatabaseExecutor _db;

  static const String tabel = 'log_kejadian';

  /// Read: log terbaru di atas, paling banyak [batas] baris.
  ///
  /// rowid (nomor urut bawaan SQLite) dipakai sebagai urutan kedua, jadi
  /// log dengan waktu sama tetap urut sesuai saat dimasukkan.
  Future<List<LogKejadian>> semua({int? batas}) async {
    final baris = await _db.query(
      tabel,
      orderBy: 'waktu DESC, rowid DESC',
      limit: batas,
    );
    return baris.map(LogKejadian.fromMap).toList();
  }

  /// Jumlah baris log; dipakai untuk memeriksa batas penyimpanan.
  Future<int> jumlah() async {
    final hasil = await _db.rawQuery('SELECT COUNT(*) FROM $tabel');
    return Sqflite.firstIntValue(hasil) ?? 0;
  }

  /// Create: menambah satu log.
  ///
  /// Bila [batas] diisi, log tertua di luar [batas] log terbaru langsung
  /// dihapus, sehingga ukuran database tidak terus membesar walaupun
  /// simulasi berjalan berjam-jam.
  Future<void> tambah(LogKejadian log, {int? batas}) async {
    await _db.insert(tabel, {...log.toMap(), 'sinkron': 0});
    if (batas != null) {
      // Angka batas dikirim lewat tanda ? (parameterized), bukan
      // disambung ke teks SQL.
      await _db.rawDelete(
        'DELETE FROM $tabel WHERE id NOT IN '
        '(SELECT id FROM $tabel ORDER BY waktu DESC, rowid DESC LIMIT ?)',
        [batas],
      );
    }
  }

  /// Update: menandai log yang laporannya sudah diterima server.
  Future<void> tandaiTerkirim(String id) async {
    await _db.update(tabel, {'terkirim': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Delete: mengosongkan riwayat (tombol "Hapus semua log").
  Future<void> hapusSemua() async {
    await _db.delete(tabel);
    // Tahap 4: seluruh log di Firestore ikut dihapus saat sinkron.
    await SinkronDao(_db).catatHapus('log', SinkronDao.semuaDokumen);
  }
}
