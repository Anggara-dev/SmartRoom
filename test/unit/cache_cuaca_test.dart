import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smart_room/services/api_exception.dart';
import 'package:smart_room/services/cuaca_service.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/penyimpanan_uji.dart';
import '../helpers/server_palsu.dart';

/// Kegunaan: memastikan pola offline-first Tahap 3 (cache SQLite suhu
/// luar dan status laporan) serta migrasi skema versi 1 ke 2.
void main() {
  final sekarang = DateTime(2026, 12, 24, 10);
  late AppDatabase database;
  late ServerPalsu server;

  setUp(() async {
    database = await bukaDatabaseUji(isiContoh: true, jam: () => sekarang);
    server = ServerPalsu();
  });
  tearDown(() => database.tutup());

  CuacaService service() => CuacaService(
      client: server.client, cache: database.cacheCuaca, jam: () => sekarang);

  test('hasil GET disimpan ke cache SQLite', () async {
    final hasil = await service().muat();

    expect(hasil.dariCache, isFalse);
    final cache = await database.cacheCuaca.baca();
    expect(cache!.cuaca, hasil.cuaca);
    expect(cache.diambil, sekarang);
  });

  test('saat offline memakai cache terakhir beserta penyebabnya', () async {
    await service().muat();
    server.offline = true;

    final hasil = await service().muat();

    expect(hasil.dariCache, isTrue);
    expect(hasil.cuaca.suhu, 29.4);
    expect(hasil.galat!.jenis, JenisGalatApi.offline);
  });

  test('offline dan cache kosong tetap melempar galat', () async {
    server.offline = true;
    await expectLater(service().muat(), throwsA(isA<ApiException>()));
  });

  test('status laporan terkirim tersimpan di SQLite', () async {
    final log = await LogState.muat(database.log);
    expect(log.semua.every((l) => !l.terkirim), isTrue);

    await log.tandaiTerkirim('l1');

    final dimuatUlang = await LogState.muat(database.log);
    expect(dimuatUlang.semua.firstWhere((l) => l.id == 'l1').terkirim, isTrue);
    expect(dimuatUlang.semua.firstWhere((l) => l.id == 'l2').terkirim, isFalse);
  });

  // Meniru HP yang sudah memasang versi Tahap 2 lalu memperbarui aplikasi.
  test('migrasi dari versi 1 mempertahankan log lama', () async {
    final dir = await Directory.systemTemp.createTemp('smart_room_');
    final lokasi = p.join(dir.path, 'v1.db');

    final v1 = await databaseFactory.openDatabase(lokasi,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            for (final sql in AppDatabase.migrasi.first) {
              await db.execute(sql);
            }
          },
        ));
    await v1.insert('log_kejadian', {
      'id': 'lama',
      'waktu': sekarang.millisecondsSinceEpoch,
      'lokasi': 'Lab Jaringan',
      'jenis': 'suhuTinggi',
      'suhu': 27.5,
      'set_point': 27.0,
      'pesan': 'Log dari versi 1',
    });
    await v1.close();

    final v2 = await bukaDatabaseUji(path: lokasi);
    expect(await v2.db.getVersion(), AppDatabase.versi);
    final log = await v2.log.semua();
    expect(log.single.pesan, 'Log dari versi 1');
    expect(log.single.terkirim, isFalse);
    expect(await v2.cacheCuaca.baca(), isNull);
    await v2.tutup();
    await dir.delete(recursive: true);
  });
}
