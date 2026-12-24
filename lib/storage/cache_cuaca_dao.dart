import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/cuaca_luar.dart';

/// Suhu luar terakhir yang tersimpan beserta waktu pengambilannya.
class CacheCuaca {
  const CacheCuaca(this.cuaca, this.diambil);

  final CuacaLuar cuaca;
  final DateTime diambil;
}

/// Operasi tabel `cache_cuaca` dengan parameterized query.
///
/// Kegunaan: menyimpan respons Open-Meteo terakhir agar halaman Suhu Luar
/// tetap berisi saat HP offline. Tabel hanya berisi satu baris (id = 1)
/// yang selalu ditimpa, dan datanya disimpan sebagai teks JSON hasil
/// [CuacaLuar.toJson].
class CacheCuacaDao {
  CacheCuacaDao(this._db);

  final DatabaseExecutor _db;

  static const String tabel = 'cache_cuaca';

  /// Create/Update: menimpa cache dengan data terbaru.
  Future<void> simpan(CuacaLuar cuaca, DateTime diambil) async {
    await _db.insert(
      tabel,
      {
        'id': 1,
        'data': jsonEncode(cuaca.toJson()),
        'diambil': diambil.millisecondsSinceEpoch,
      },
      // Baris id = 1 yang sudah ada diganti, bukan ditambah.
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Read: cache terakhir, atau null bila belum ada atau isinya rusak.
  Future<CacheCuaca?> baca() async {
    final baris =
        await _db.query(tabel, where: 'id = ?', whereArgs: [1], limit: 1);
    if (baris.isEmpty) return null;
    try {
      final data = jsonDecode(baris.first['data'] as String);
      return CacheCuaca(
        CuacaLuar.fromJson(data as Map<String, dynamic>),
        DateTime.fromMillisecondsSinceEpoch(baris.first['diambil'] as int),
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
