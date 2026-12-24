import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/models/perangkat.dart';
import 'package:smart_room/services/auth_service.dart';
import 'package:smart_room/services/sinkron_service.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/state/otomasi_state.dart';
import 'package:smart_room/state/perangkat_state.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:smart_room/storage/preferensi_storage.dart';

import '../helpers/penyimpanan_uji.dart';

/// Kegunaan: memastikan sinkronisasi offline-first SQLite <-> Firestore
/// (Tahap 4) memakai Firestore palsu di memori (fake_cloud_firestore).
void main() {
  final sekarang = DateTime(2026, 12, 24, 9);
  const rafa = Pengguna(uid: 'uid-rafa', email: 'rafa@ith.ac.id');
  const lain = Pengguna(uid: 'uid-lain', email: 'lain@ith.ac.id');

  late AppDatabase database;
  late FakeFirebaseFirestore cloud;
  late PreferensiStorage preferensi;
  late PerangkatState perangkat;
  late OtomasiState otomasi;
  late LogState log;
  late SinkronService sinkron;

  setUp(() async {
    pakaiPreferensiUji();
    preferensi = PreferensiStorage();
    database = await bukaDatabaseUji(isiContoh: true, jam: () => sekarang);
    cloud = FakeFirebaseFirestore();
    perangkat = await PerangkatState.muat(database.perangkat);
    otomasi = await OtomasiState.muat(database.aturan);
    log = await LogState.muat(database.log);
    sinkron = SinkronService(
      firestore: cloud,
      database: database,
      preferensi: preferensi,
      perangkat: perangkat,
      otomasi: otomasi,
      log: log,
      interval: null, // sinkron hanya saat dipanggil test
      jam: () => sekarang,
    );
  });

  tearDown(() async {
    sinkron.berhenti();
    await database.tutup();
  });

  /// Memberi waktu listener snapshots() memproses perubahan.
  Future<void> tunggu() => Future<void>.delayed(const Duration(milliseconds: 50));

  Future<Map<String, Map<String, dynamic>>> isiCloud(
      Pengguna p, String koleksi) async {
    final hasil =
        await cloud.collection('users').doc(p.uid).collection(koleksi).get();
    return {for (final d in hasil.docs) d.id: d.data()};
  }

  test('akun baru: data lokal diambil alih dan dikirim ke cloud', () async {
    await sinkron.mulai(rafa);

    expect(await isiCloud(rafa, 'perangkat'), hasLength(6));
    expect((await isiCloud(rafa, 'aturan'))['a1']!['setPoint'], 28);
    expect(await isiCloud(rafa, 'log'), hasLength(2));
    final dok = await cloud.collection('users').doc(rafa.uid).get();
    expect(dok.data()!['email'], 'rafa@ith.ac.id');
    expect(sinkron.jumlahTertunda, 0);
    expect(await preferensi.bacaUidDataLokal(), rafa.uid);
  });

  test('perubahan lokal dikirim saat sinkronkan', () async {
    await sinkron.mulai(rafa);

    await otomasi.setSetPoint('a1', 26);
    await sinkron.perbaruiJumlahTertunda();
    expect(sinkron.jumlahTertunda, 1);

    expect(await sinkron.sinkronkan(), 0);
    expect((await isiCloud(rafa, 'aturan'))['a1']!['setPoint'], 26);
  });

  test('hapus perangkat dan hapus semua log ikut terhapus di cloud',
      () async {
    await sinkron.mulai(rafa);

    await perangkat.hapus('p1');
    await log.hapusSemua();
    await sinkron.sinkronkan();

    expect((await isiCloud(rafa, 'perangkat')).containsKey('p1'), isFalse);
    expect(await isiCloud(rafa, 'log'), isEmpty);
    expect(sinkron.jumlahTertunda, 0);
  });

  test('cloud sudah berisi: data contoh di HP diganti data cloud', () async {
    final akun = cloud.collection('users').doc(rafa.uid);
    await akun.collection('perangkat').doc('x1').set(Perangkat(
          id: 'x1',
          nama: 'Sensor Lab Multimedia',
          lokasi: 'Lab Multimedia',
          jenis: JenisPerangkat.sensorSuhu,
          nilaiTerakhir: 26.5,
          diperbarui: sekarang,
        ).toFirestore());
    await akun
        .collection('aturan')
        .doc('y1')
        .set(const AturanOtomasi(
                id: 'y1', lokasi: 'Lab Multimedia', setPoint: 26)
            .toFirestore());

    await sinkron.mulai(rafa);
    await tunggu();

    expect(perangkat.semua.map((p) => p.id), ['x1']);
    expect(otomasi.semua.single.lokasi, 'Lab Multimedia');
    // Data contoh tidak ikut terkirim ke cloud.
    expect(await isiCloud(rafa, 'perangkat'), hasLength(1));
  });

  test('perubahan di cloud langsung masuk ke state (realtime)', () async {
    await sinkron.mulai(rafa);

    await cloud
        .collection('users')
        .doc(rafa.uid)
        .collection('aturan')
        .doc('a1')
        .update({'setPoint': 30.5});
    await tunggu();

    expect(otomasi.cari('a1')!.setPoint, 30.5);
  });

  test('perubahan lokal yang belum terkirim tidak ditimpa cloud', () async {
    await sinkron.mulai(rafa);
    await otomasi.setSetPoint('a1', 25);

    await cloud
        .collection('users')
        .doc(rafa.uid)
        .collection('aturan')
        .doc('a1')
        .update({'setPoint': 31.0});
    await tunggu();
    expect(otomasi.cari('a1')!.setPoint, 25);

    await sinkron.sinkronkan();
    expect((await isiCloud(rafa, 'aturan'))['a1']!['setPoint'], 25);
  });

  test('keluar lalu masuk lagi: data akun dimuat ulang dari cloud', () async {
    await sinkron.mulai(rafa);
    await perangkat.tambah(Perangkat(
      id: 'baru',
      nama: 'Sensor Pintu',
      lokasi: 'Lab Jaringan',
      jenis: JenisPerangkat.sensorSuhu,
      nilaiTerakhir: 27,
      diperbarui: sekarang,
    ));

    await sinkron.akhiri();
    expect(perangkat.cari('baru'), isNull);
    expect(perangkat.jumlah, 6); // data contoh diisi lagi
    expect(await preferensi.bacaUidDataLokal(), isNull);
    expect((await isiCloud(rafa, 'perangkat')).containsKey('baru'), isTrue);

    await sinkron.mulai(rafa);
    await tunggu();
    expect(perangkat.cari('baru')?.nama, 'Sensor Pintu');
  });

  test('akun lain di HP yang sama tidak melihat data akun pertama',
      () async {
    await sinkron.mulai(rafa);
    await perangkat.tambah(Perangkat(
      id: 'milik_rafa',
      nama: 'Sensor Rafa',
      lokasi: 'Lab Komputer 1',
      jenis: JenisPerangkat.sensorSuhu,
      nilaiTerakhir: 26,
      diperbarui: sekarang,
    ));
    await sinkron.akhiri();

    await sinkron.mulai(lain);
    await tunggu();

    expect(perangkat.cari('milik_rafa'), isNull);
    expect((await isiCloud(lain, 'perangkat')).containsKey('milik_rafa'),
        isFalse);
    expect(await isiCloud(lain, 'perangkat'), hasLength(6));
  });

  test('model toFirestore lalu fromFirestore menghasilkan object yang sama',
      () {
    final p = Perangkat(
      id: 'p9',
      nama: 'AC Lab',
      lokasi: 'Lab',
      jenis: JenisPerangkat.pendingin,
      nilaiTerakhir: 24,
      aktif: false,
      diperbarui: sekarang,
    );
    const a = AturanOtomasi(id: 'a9', lokasi: 'Lab', setPoint: 27.5);
    final l = LogKejadian(
      id: 'l9',
      waktu: sekarang,
      lokasi: 'Lab',
      jenis: JenisLog.suhuTinggi,
      suhu: 28.1,
      setPoint: 27.5,
      pesan: 'Suhu tinggi',
      terkirim: true,
    );

    expect(Perangkat.fromFirestore('p9', p.toFirestore()), p);
    expect(AturanOtomasi.fromFirestore('a9', a.toFirestore()), a);
    expect(LogKejadian.fromFirestore('l9', l.toFirestore()), l);
    expect(p.toFirestore()['aktif'], isFalse); // bool, bukan 0/1
  });
}
