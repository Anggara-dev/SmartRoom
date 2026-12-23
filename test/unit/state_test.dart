import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/models/perangkat.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/state/monitor_state.dart';
import 'package:smart_room/state/otomasi_state.dart';
import 'package:smart_room/state/perangkat_state.dart';

import '../helpers/sumber_suhu_palsu.dart';

final _waktu = DateTime(2026, 12, 23, 8);

Perangkat _sensor(String id, String lokasi, double suhu, {bool aktif = true}) =>
    Perangkat(
      id: id,
      nama: 'Sensor $id',
      lokasi: lokasi,
      jenis: JenisPerangkat.sensorSuhu,
      nilaiTerakhir: suhu,
      aktif: aktif,
      diperbarui: _waktu,
    );

Perangkat _ac(String id, String lokasi, {bool menyala = false}) => Perangkat(
      id: id,
      nama: 'AC $id',
      lokasi: lokasi,
      jenis: JenisPerangkat.pendingin,
      nilaiTerakhir: 24,
      aktif: menyala,
      diperbarui: _waktu,
    );

/// Kegunaan: menguji state Provider tanpa tampilan, termasuk satu
/// langkah monitoring lengkap (sensor, otomasi, dan log).
void main() {
  group('PerangkatState', () {
    test('suhu ruangan = rata-rata sensor online saja', () {
      final state = PerangkatState(awal: [
        _sensor('s1', 'Lab', 26),
        _sensor('s2', 'Lab', 28),
        _sensor('s3', 'Lab', 40, aktif: false), // offline, diabaikan
        _ac('ac1', 'Lab'),
      ]);
      expect(state.suhuRuangan('Lab'), 27);
      expect(state.suhuRuangan('Gudang'), isNull);
    });

    test('filter lokasi dan notifikasi ke listener', () async {
      final state = PerangkatState(awal: [
        _sensor('s1', 'Lab A', 26),
        _sensor('s2', 'Lab B', 27),
      ]);
      var notifikasi = 0;
      state.addListener(() => notifikasi++);

      state.setFilterLokasi('Lab B');

      expect(state.tampil.map((p) => p.id), ['s2']);
      expect(notifikasi, 1);
      // Filter kembali ke Semua bila perangkat terakhir di lokasi dihapus.
      await state.hapus('s2');
      expect(state.filterLokasi, isNull);
    });
  });

  group('OtomasiState', () {
    test('set point dibulatkan 0,5 dan dibatasi rentangnya', () async {
      final state = OtomasiState(awal: const [
        AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 27),
      ]);
      await state.setSetPoint('a1', 27.3);
      expect(state.cari('a1')!.setPoint, 27.5);
      await state.setSetPoint('a1', 50);
      expect(state.cari('a1')!.setPoint, AturanOtomasi.setPointMaks);
    });

    test('satu lokasi hanya boleh punya satu aturan', () async {
      final state = OtomasiState(awal: const [
        AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 27),
      ]);
      final berhasil = await state
          .tambah(const AturanOtomasi(id: 'a2', lokasi: 'Lab', setPoint: 25));
      expect(berhasil, isFalse);
      expect(state.semua, hasLength(1));
    });
  });

  group('LogState', () {
    test('log terbaru di atas dan filter per jenis', () async {
      LogKejadian log(String id, int menit, JenisLog jenis) => LogKejadian(
            id: id,
            waktu: _waktu.add(Duration(minutes: menit)),
            lokasi: 'Lab',
            jenis: jenis,
            suhu: 28,
            setPoint: 27,
            pesan: id,
          );
      final state = LogState(awal: [log('lama', 1, JenisLog.suhuTinggi)]);
      await state.tambah(log('baru', 5, JenisLog.pendinginNyala));

      expect(state.semua.map((l) => l.id), ['baru', 'lama']);
      state.setFilter(JenisLog.suhuTinggi);
      expect(state.tampil.map((l) => l.id), ['lama']);
    });
  });

  group('MonitorState', () {
    late PerangkatState perangkat;
    late OtomasiState otomasi;
    late LogState log;
    late SumberSuhuPalsu sumber;
    late MonitorState monitor;

    setUp(() {
      perangkat = PerangkatState(awal: [
        _sensor('s1', 'Lab', 27.8),
        _ac('ac1', 'Lab'),
      ]);
      otomasi = OtomasiState(awal: const [
        AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 28),
      ]);
      log = LogState();
      sumber = SumberSuhuPalsu();
      monitor = MonitorState(
        perangkat: perangkat,
        otomasi: otomasi,
        log: log,
        sumber: sumber,
        jam: () => _waktu,
      );
    });

    tearDown(() => monitor.dispose());

    test('suhu melewati set point: AC dinyalakan dan dua log dicatat',
        () async {
      sumber.nilai['s1'] = 28.4;

      await monitor.langkah();

      expect(perangkat.cari('s1')!.nilaiTerakhir, 28.4);
      expect(perangkat.pendinginMenyala('Lab'), isTrue);
      expect(log.semua.map((l) => l.jenis),
          containsAll([JenisLog.suhuTinggi, JenisLog.pendinginNyala]));
      expect(monitor.jumlahLangkah, 1);
    });

    test('setelah suhu turun sampai batas mati, AC dimatikan', () async {
      sumber.nilai['s1'] = 28.4;
      await monitor.langkah(); // AC menyala
      sumber.nilai['s1'] = 26.8;

      await monitor.langkah();

      expect(perangkat.pendinginMenyala('Lab'), isFalse);
      expect(log.semua.first.jenis, JenisLog.pendinginMati);
      // Langkah kedua membaca sensor dengan status AC menyala.
      expect(sumber.riwayatPendingin, [false, true]);
    });

    test('mulai dan hentikan mengubah status berjalan', () {
      monitor.mulai();
      expect(monitor.berjalan, isTrue);
      monitor.hentikan();
      expect(monitor.berjalan, isFalse);
    });
  });
}
