import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_room/main.dart';
import 'package:smart_room/pages/main_shell.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/state/monitor_state.dart';
import 'package:smart_room/state/otomasi_state.dart';
import 'package:smart_room/state/perangkat_state.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:sqflite/sqflite.dart';

import '../test/helpers/auth_palsu.dart';
import '../test/helpers/sumber_suhu_palsu.dart';

/// Integration test alur utama SmartRoom (Tahap 5).
///
/// Dijalankan di HP atau emulator Android:
///   flutter test integration_test/app_test.dart
///
/// Kegunaan: memastikan alur yang dipakai petugas lab berjalan dari awal
/// sampai akhir dengan SQLite asli di HP: login, tambah perangkat, tambah
/// aturan otomasi, simulasi suhu tinggi sampai muncul log, lalu keluar.
/// Login memakai layanan akun palsu dan database di memori, sehingga test
/// tidak membutuhkan project Firebase dan tidak menyentuh data asli di HP.
/// Firebase sendiri diuji manual sesuai docs/FIREBASE.md.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login, tambah perangkat dan aturan, log suhu tinggi, keluar',
      (tester) async {
    await jalankanAlurUtama(tester);
  });
}

/// Membuka SQLite di memori dengan plugin sqflite asli.
Future<AppDatabase> bukaDatabase(DateTime Function() jam) =>
    AppDatabase.buka(path: inMemoryDatabasePath, jam: jam);

Future<void> jalankanAlurUtama(WidgetTester tester) async {
  final sekarang = DateTime(2026, 12, 24, 9);
  const email = 'petugas@ith.ac.id';
  const sandi = 'uji123456';

  // Di HP/emulator, binding integration test tidak memasang TestTextInput
  // (keyboard asli yang dipakai), sehingga enterText kedua ke kolom yang
  // sama tidak sampai. Dipasang manual agar input teks deterministik.
  tester.testTextInput.register();

  late AppDatabase database;
  late PerangkatState perangkat;
  late OtomasiState otomasi;
  late LogState log;
  await tester.runAsync(() async {
    database = await bukaDatabase(() => sekarang);
    perangkat = await PerangkatState.muat(database.perangkat);
    otomasi = await OtomasiState.muat(database.aturan);
    log = await LogState.muat(database.log);
  });

  // Sensor Ruang Server (p5, awalnya 22,8 °C) dibuat membaca 30 °C,
  // melewati set point ruangan itu (24 °C).
  await tester.pumpWidget(SmartRoomApp(
    sekarang: sekarang,
    sumberSuhu: SumberSuhuPalsu({'p5': 30.0}),
    perangkat: perangkat,
    otomasi: otomasi,
    log: log,
    authService: AuthServicePalsu(akun: {email: sandi}),
  ));
  await tester.pumpAndSettle();

  // 1. Login: kata sandi salah ditolak, yang benar membuka dasbor.
  await tester.enterText(find.byKey(const Key('input_email')), email);
  await tester.enterText(find.byKey(const Key('input_sandi')), 'salah999');
  await tester.tap(find.byKey(const Key('tombol_masuk')));
  await tester.pumpAndSettle();
  expect(find.text('Email atau kata sandi salah.'), findsOneWidget);

  await tester.enterText(find.byKey(const Key('input_sandi')), sandi);
  await tester.tap(find.byKey(const Key('tombol_masuk')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('ruangan_Lab Jaringan')), findsOneWidget);

  // 2. Tambah perangkat baru di ruangan baru.
  await tester.tap(find.text('Perangkat').last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('fab_tambah_perangkat')));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.byKey(const Key('field_nama_perangkat')), 'Sensor Lab Multimedia');
  await tester.enterText(
      find.byKey(const Key('field_lokasi_perangkat')), 'Lab Multimedia');
  await tester.enterText(find.byKey(const Key('field_nilai_perangkat')), '26');
  await tester.ensureVisible(find.byKey(const Key('tombol_simpan_perangkat')));
  await tester.tap(find.byKey(const Key('tombol_simpan_perangkat')));
  await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pumpAndSettle();
  expect(find.text('Sensor Lab Multimedia'), findsOneWidget);

  // 3. Tambah aturan otomasi untuk ruangan baru.
  await tester.tap(find.text('Otomasi').last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('fab_tambah_aturan')));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.byKey(const Key('field_lokasi_aturan')), 'Lab Multimedia');
  await tester.ensureVisible(find.byKey(const Key('tombol_simpan_aturan')));
  await tester.tap(find.byKey(const Key('tombol_simpan_aturan')));
  await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pumpAndSettle();
  expect(otomasi.aturanUntuk('Lab Multimedia'), isNotNull);

  // 4. Satu langkah simulasi: suhu Ruang Server naik ke 30 °C memicu log.
  final monitor = Provider.of<MonitorState>(
      tester.element(find.byType(MainShell)),
      listen: false);
  await tester.runAsync(monitor.langkah);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log').last);
  await tester.pumpAndSettle();
  expect(find.textContaining('Suhu Ruang Server 30,0 °C melampaui'),
      findsOneWidget);

  // 5. Data tersimpan di SQLite, bukan hanya di memori.
  late int jumlahPerangkat;
  await tester.runAsync(() async {
    jumlahPerangkat = (await database.perangkat.semua()).length;
  });
  expect(jumlahPerangkat, 7);

  // 6. Keluar kembali ke halaman Login.
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('menu_keluar')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('konfirmasi_keluar')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('tombol_masuk')), findsOneWidget);

  await tester.runAsync(database.tutup);
}
