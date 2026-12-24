import 'package:sqflite/sqflite.dart';

import '../models/perangkat.dart';
import 'sinkron_dao.dart';

/// Operasi CRUD tabel `perangkat` dengan parameterized query.
///
/// Kegunaan: dipakai PerangkatState untuk menyimpan dan membaca sensor
/// serta pendingin tanpa menulis SQL di state atau halaman.
class PerangkatDao {
  /// Koneksi database diberikan oleh AppDatabase, bukan dibuat di sini.
  PerangkatDao(this._db);

  /// DatabaseExecutor adalah tipe induk Database dan Transaction, jadi
  /// DAO ini juga dapat dipakai di dalam transaksi.
  final DatabaseExecutor _db;

  /// Nama tabel ditulis sekali di sini agar tidak salah ketik.
  static const String tabel = 'perangkat';

  /// Read: semua perangkat terurut lokasi lalu nama.
  Future<List<Perangkat>> semua() async {
    final baris = await _db.query(tabel, orderBy: 'lokasi ASC, nama ASC');
    // Setiap baris tabel (Map) diubah menjadi object Perangkat.
    return baris.map(Perangkat.fromMap).toList();
  }

  /// Read: satu perangkat berdasarkan id, atau null bila tidak ada.
  Future<Perangkat?> cari(String id) async {
    // Tanda ? diisi oleh whereArgs, sehingga id tidak pernah dibaca
    // sebagai perintah SQL (aman dari SQL injection).
    final baris =
        await _db.query(tabel, where: 'id = ?', whereArgs: [id], limit: 1);
    return baris.isEmpty ? null : Perangkat.fromMap(baris.first);
  }

  /// Create: menambah perangkat baru.
  Future<void> tambah(Perangkat perangkat) async {
    // sinkron 0 = belum terkirim ke Firestore (dipakai Tahap 4).
    await _db.insert(tabel, {...perangkat.toMap(), 'sinkron': 0});
  }

  /// Update: mengganti satu perangkat dengan id yang sama.
  Future<void> ubah(Perangkat perangkat) async {
    // sinkron dikembalikan ke 0 karena isi baris berubah dan perlu
    // dikirim ulang ke Firestore.
    await _db.update(
      tabel,
      {...perangkat.toMap(), 'sinkron': 0},
      where: 'id = ?',
      whereArgs: [perangkat.id],
    );
  }

  /// Update banyak perangkat sekaligus dalam satu batch.
  ///
  /// Kegunaan: setiap langkah simulasi mengubah nilai beberapa sensor dan
  /// kadang beberapa pendingin. Satu batch jauh lebih cepat daripada
  /// memanggil [ubah] berkali-kali.
  Future<void> ubahBanyak(List<Perangkat> daftar) async {
    if (daftar.isEmpty) return;
    final batch = _db.batch();
    for (final p in daftar) {
      batch.update(
        tabel,
        {...p.toMap(), 'sinkron': 0},
        where: 'id = ?',
        whereArgs: [p.id],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Delete: menghapus perangkat berdasarkan id.
  Future<void> hapus(String id) async {
    // Wajib memakai where; tanpa where seluruh isi tabel akan terhapus.
    await _db.delete(tabel, where: 'id = ?', whereArgs: [id]);
    // Tahap 4: dokumen Firestore-nya ikut dihapus saat sinkron berikutnya.
    await SinkronDao(_db).catatHapus('perangkat', id);
  }
}
