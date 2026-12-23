import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/models/perangkat.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/state/monitor_state.dart';
import 'package:smart_room/state/otomasi_state.dart';
import 'package:smart_room/state/perangkat_state.dart';
import 'package:smart_room/storage/app_database.dart';

import '../helpers/penyimpanan_uji.dart';
import '../helpers/sumber_suhu_palsu.dart';

final _waktu = DateTime(2026, 12, 23, 8);

/// Kegunaan: memastikan perubahan yang dilakukan lewat state benar-benar
/// tersimpan di SQLite. Setiap test menulis lewat state, menutup
/// database, lalu membukanya lagi, seperti aplikasi yang ditutup lalu
/// dibuka.
void main() {
  late Directory dir;
  late String lokasi;

  // Database disimpan di folder sementara agar tetap ada saat ditutup,
  // lalu folder dihapus setelah test selesai.
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('smart_room_state_');
    lokasi = p.join(dir.path, 'uji.db');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  /// Membuka database dengan 3 ruangan data contoh.
  Future<AppDatabase> buka() =>
      bukaDatabaseUji(path: lokasi, isiContoh: true, jam: () => _waktu);

  test('PerangkatState: tambah, ubah status, dan hapus tersimpan', () async {
    var db = await buka();
    final state = await PerangkatState.muat(db.perangkat);

    await state.tambah(Perangkat(
      id: 'baru',
      nama: 'Sensor Gudang',
      lokasi: 'Gudang',
      jenis: JenisPerangkat.sensorSuhu,
      nilaiTerakhir: 25,
      diperbarui: _waktu,
    ));
    await state.toggleAktif('p3', waktu: _waktu); // sensor jadi offline
    await state.hapus('p5');
    await db.tutup();

    db = await buka();
    final dimuatLagi = await PerangkatState.muat(db.perangkat);
    expect(dimuatLagi.cari('baru')!.lokasi, 'Gudang');
    expect(dimuatLagi.cari('p3')!.aktif, isFalse);
    expect(dimuatLagi.cari('p5'), isNull);
    await db.tutup();
  });

  test('OtomasiState: set point dan saklar otomasi tersimpan', () async {
    var db = await buka();
    final state = await OtomasiState.muat(db.aturan);

    await state.setSetPoint('a1', 25.3); // dibulatkan menjadi 25,5
    await state.setAktif('a2', false);
    await db.tutup();

    db = await buka();
    final dimuatLagi = await OtomasiState.muat(db.aturan);
    expect(dimuatLagi.cari('a1')!.setPoint, 25.5);
    expect(dimuatLagi.cari('a2')!.aktif, isFalse);
    await db.tutup();
  });

  test('LogState: hapus semua log tersimpan', () async {
    var db = await buka();
    final state = await LogState.muat(db.log);
    expect(state.jumlah, 2); // dua log contoh

    await state.hapusSemua();
    await db.tutup();

    db = await buka();
    expect((await LogState.muat(db.log)).jumlah, 0);
    await db.tutup();
  });

  test('MonitorState: suhu sensor, status AC, dan log tersimpan', () async {
    var db = await buka();
    final perangkat = await PerangkatState.muat(db.perangkat);
    final otomasi = await OtomasiState.muat(db.aturan);
    final log = await LogState.muat(db.log);
    // Data contoh: sensor p1 di Lab Komputer 1 bersuhu 27,4 °C dengan set
    // point 28 °C dan AC p2 mati. Suhu dinaikkan ke 28,6 °C.
    final monitor = MonitorState(
      perangkat: perangkat,
      otomasi: otomasi,
      log: log,
      sumber: SumberSuhuPalsu({'p1': 28.6}),
      jam: () => _waktu.add(const Duration(minutes: 30)),
    );

    await monitor.langkah();
    monitor.dispose();
    await db.tutup();

    db = await buka();
    final perangkatLagi = await PerangkatState.muat(db.perangkat);
    final logLagi = await LogState.muat(db.log);
    expect(perangkatLagi.cari('p1')!.nilaiTerakhir, 28.6);
    expect(perangkatLagi.pendinginMenyala('Lab Komputer 1'), isTrue);
    expect(
      logLagi.semua.where((l) => l.lokasi == 'Lab Komputer 1').map((l) => l.jenis),
      containsAll([JenisLog.suhuTinggi, JenisLog.pendinginNyala]),
    );
    await db.tutup();
  });

  test('state tanpa penyimpanan tetap bekerja di memori', () async {
    // Dipakai widget test: tidak ada DAO, jadi tidak ada SQLite.
    final state = OtomasiState(awal: const [
      AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 27),
    ]);
    await state.setSetPoint('a1', 30);
    expect(state.cari('a1')!.setPoint, 30);
  });
}
