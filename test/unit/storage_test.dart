import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/models/perangkat.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/penyimpanan_uji.dart';

final _waktu = DateTime(2026, 12, 23, 8);

Perangkat _sensor(String id, {String lokasi = 'Lab', double suhu = 26}) =>
    Perangkat(
      id: id,
      nama: 'Sensor $id',
      lokasi: lokasi,
      jenis: JenisPerangkat.sensorSuhu,
      nilaiTerakhir: suhu,
      diperbarui: _waktu,
    );

LogKejadian _log(String id, int menit) => LogKejadian(
      id: id,
      waktu: _waktu.add(Duration(minutes: menit)),
      lokasi: 'Lab',
      jenis: JenisLog.suhuTinggi,
      suhu: 28,
      setPoint: 27,
      pesan: 'log $id',
    );

/// Kegunaan: memastikan tabel SQLite dan perintah CRUD di lib/storage
/// bekerja dengan benar tanpa perlu menjalankan aplikasi di HP.
void main() {
  late AppDatabase database;

  // Setiap test memakai database kosong yang baru, jadi hasil satu test
  // tidak memengaruhi test lain.
  setUp(() async {
    database = await bukaDatabaseUji();
  });

  tearDown(() async {
    await database.tutup();
  });

  group('AppDatabase', () {
    // sqlite_master adalah tabel bawaan SQLite yang berisi daftar tabel.
    test('skema versi 3 membuat tabel data, cache, dan hapus tertunda',
        () async {
      final baris = await database.db.rawQuery(
        'SELECT name FROM sqlite_master WHERE type = ? ORDER BY name',
        ['table'],
      );
      final tabel = baris.map((b) => b['name']).toList();

      expect(AppDatabase.versi, 3);
      expect(
          tabel,
          containsAll([
            'perangkat',
            'aturan_otomasi',
            'log_kejadian',
            'cache_cuaca',
            'hapus_tertunda',
          ]));
    });

    // Memakai file sungguhan agar database bisa ditutup lalu dibuka lagi,
    // seperti aplikasi yang ditutup lalu dibuka.
    test('data contoh hanya dimasukkan saat database pertama dibuat',
        () async {
      final dir = await Directory.systemTemp.createTemp('smart_room_');
      final lokasi = p.join(dir.path, 'uji.db');

      var db = await bukaDatabaseUji(
          path: lokasi, isiContoh: true, jam: () => _waktu);
      expect(await db.perangkat.semua(), hasLength(6));
      expect(await db.aturan.semua(), hasLength(3));
      expect(await db.log.semua(), hasLength(2));

      await db.perangkat.hapus('p1');
      await db.tutup();

      // Dibuka lagi: onCreate tidak berjalan, jadi data contoh tidak
      // dimasukkan ulang dan perangkat yang dihapus tetap terhapus.
      db = await bukaDatabaseUji(
          path: lokasi, isiContoh: true, jam: () => _waktu);
      expect(await db.perangkat.semua(), hasLength(5));
      expect(await db.perangkat.cari('p1'), isNull);

      await db.tutup();
      await dir.delete(recursive: true);
    });
  });

  group('PerangkatDao', () {
    test('tambah, cari, ubah, lalu hapus perangkat', () async {
      final dao = database.perangkat;
      final sensor = _sensor('s1');

      await dao.tambah(sensor);
      expect(await dao.cari('s1'), sensor);

      await dao.ubah(sensor.copyWith(nama: 'Sensor Pintu', aktif: false));
      final hasil = await dao.cari('s1');
      expect(hasil!.nama, 'Sensor Pintu');
      expect(hasil.aktif, isFalse);

      await dao.hapus('s1');
      expect(await dao.cari('s1'), isNull);
    });

    test('ubahBanyak memperbarui beberapa baris sekaligus', () async {
      final dao = database.perangkat;
      await dao.tambah(_sensor('s1', suhu: 26));
      await dao.tambah(_sensor('s2', suhu: 27));

      await dao.ubahBanyak([
        _sensor('s1', suhu: 28.5),
        _sensor('s2', suhu: 29.1),
      ]);

      final semua = await dao.semua();
      expect(semua.map((s) => s.nilaiTerakhir), [28.5, 29.1]);
    });

    test('parameterized query: teks berbahaya tidak dibaca sebagai SQL',
        () async {
      final dao = database.perangkat;
      await dao.tambah(_sensor('s1'));

      // Bila id disambung langsung ke SQL, teks ini akan cocok dengan
      // semua baris (atau menghapus semuanya). Dengan whereArgs, teks ini
      // hanya dianggap sebagai id biasa yang tidak ada.
      const serangan = "x' OR '1'='1";
      expect(await dao.cari(serangan), isNull);
      await dao.hapus(serangan);
      expect(await dao.semua(), hasLength(1));
    });
  });

  group('AturanDao', () {
    test('menyimpan set point dan menolak lokasi ganda', () async {
      final dao = database.aturan;
      const aturan = AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 27);

      await dao.tambah(aturan);
      await dao.ubah(aturan.copyWith(setPoint: 25.5, aktif: false));
      final hasil = await dao.cari('a1');
      expect(hasil!.setPoint, 25.5);
      expect(hasil.aktif, isFalse);

      // Kolom lokasi bersifat UNIQUE: satu ruangan satu aturan.
      await expectLater(
        dao.tambah(const AturanOtomasi(id: 'a2', lokasi: 'Lab', setPoint: 30)),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('LogDao', () {
    test('hanya menyimpan log terbaru sebanyak batas', () async {
      final dao = database.log;
      for (var i = 1; i <= 5; i++) {
        await dao.tambah(_log('l$i', i), batas: 3);
      }

      expect(await dao.jumlah(), 3);
      // Terbaru di atas; l1 dan l2 (tertua) sudah dibuang.
      expect((await dao.semua()).map((l) => l.id), ['l5', 'l4', 'l3']);

      await dao.hapusSemua();
      expect(await dao.jumlah(), 0);
    });
  });
}
