import 'package:sqflite/sqflite.dart';

import '../models/aturan_otomasi.dart';
import 'sinkron_dao.dart';

/// Operasi CRUD tabel `aturan_otomasi` dengan parameterized query.
///
/// Kegunaan: menyimpan set point dan status otomasi setiap ruangan agar
/// tidak kembali ke nilai awal saat aplikasi dibuka lagi.
class AturanDao {
  AturanDao(this._db);

  final DatabaseExecutor _db;

  static const String tabel = 'aturan_otomasi';

  /// Read: semua aturan terurut nama lokasi.
  Future<List<AturanOtomasi>> semua() async {
    final baris = await _db.query(tabel, orderBy: 'lokasi ASC');
    return baris.map(AturanOtomasi.fromMap).toList();
  }

  /// Read: aturan berdasarkan id, atau null bila tidak ada.
  Future<AturanOtomasi?> cari(String id) async {
    final baris =
        await _db.query(tabel, where: 'id = ?', whereArgs: [id], limit: 1);
    return baris.isEmpty ? null : AturanOtomasi.fromMap(baris.first);
  }

  /// Create: menambah aturan. Melempar DatabaseException bila lokasinya
  /// sudah punya aturan (kolom lokasi bersifat UNIQUE).
  Future<void> tambah(AturanOtomasi aturan) async {
    await _db.insert(tabel, {...aturan.toMap(), 'sinkron': 0});
  }

  /// Update: dipakai saat slider set point digeser atau switch otomasi
  /// ditekan.
  Future<void> ubah(AturanOtomasi aturan) async {
    await _db.update(
      tabel,
      {...aturan.toMap(), 'sinkron': 0},
      where: 'id = ?',
      whereArgs: [aturan.id],
    );
  }

  /// Delete: menghapus aturan berdasarkan id.
  Future<void> hapus(String id) async {
    await _db.delete(tabel, where: 'id = ?', whereArgs: [id]);
    // Tahap 4: dokumen Firestore-nya ikut dihapus saat sinkron berikutnya.
    await SinkronDao(_db).catatHapus('aturan', id);
  }
}
