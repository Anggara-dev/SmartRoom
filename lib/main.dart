import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/contoh_data.dart';
import 'pages/main_shell.dart';
import 'services/cuaca_service.dart';
import 'services/laporan_service.dart';
import 'services/simulator_sensor.dart';
import 'state/log_state.dart';
import 'state/monitor_state.dart';
import 'state/otomasi_state.dart';
import 'state/perangkat_state.dart';
import 'state/settings_state.dart';
import 'storage/app_database.dart';
import 'storage/preferensi_storage.dart';
import 'utils/app_theme.dart';

/// Membuka penyimpanan lokal dulu, lalu menjalankan aplikasi.
///
/// Data dibaca dari SQLite dan shared_preferences sebelum frame pertama
/// (offline-first), sehingga perangkat, set point, log, tema, dan interval
/// simulasi langsung tampil seperti saat aplikasi terakhir ditutup,
/// walaupun HP tidak terhubung ke internet.
Future<void> main() async {
  // Wajib dipanggil lebih dulu karena plugin (sqflite dan
  // shared_preferences) dipakai sebelum runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Membuka smart_room.db; pada pemasangan pertama file, tabel, dan data
  // contoh dibuat di sini.
  final database = await AppDatabase.buka();
  final settings = await SettingsState.muat(PreferensiStorage());

  // Setiap state dikirim dalam keadaan sudah terisi data dari perangkat.
  // Di aplikasi sungguhan simulasi sensor langsung berjalan agar dasbor
  // terlihat realtime sejak dibuka.
  runApp(SmartRoomApp(
    simulasiOtomatis: true,
    settings: settings,
    perangkat: await PerangkatState.muat(database.perangkat),
    otomasi: await OtomasiState.muat(database.aturan),
    log: await LogState.muat(database.log),
    // REST API (Tahap 3): hasil GET suhu luar disimpan ke cache SQLite.
    cuacaService: CuacaService(cache: database.cacheCuaca),
    laporanService: LaporanService(),
  ));
}

/// Akar aplikasi: seluruh state Provider dipasang di atas MaterialApp.
class SmartRoomApp extends StatelessWidget {
  const SmartRoomApp({
    super.key,
    this.simulasiOtomatis = false,
    this.sumberSuhu,
    this.sekarang,
    this.settings,
    this.perangkat,
    this.otomasi,
    this.log,
    this.cuacaService,
    this.laporanService,
  });

  /// True: simulasi langsung berjalan. Bawaan false agar widget test
  /// tidak terganggu timer yang terus berjalan.
  final bool simulasiOtomatis;

  /// Sumber suhu; dapat diganti sumber palsu saat pengujian.
  final SumberSuhu? sumberSuhu;

  /// Waktu acuan data contoh; dapat diisi saat pengujian.
  final DateTime? sekarang;

  /// State yang sudah dimuat dari penyimpanan oleh [main].
  ///
  /// Bila dikosongkan (misalnya pada widget test), dipakai state di
  /// memori berisi data contoh sehingga test tidak membutuhkan SQLite.
  final SettingsState? settings;
  final PerangkatState? perangkat;
  final OtomasiState? otomasi;
  final LogState? log;

  /// Layanan REST API (Tahap 3). Bila null (widget test yang tidak
  /// menguji API), halaman Suhu Luar menampilkan keterangan dan tombol
  /// "Kirim laporan" disembunyikan, sehingga test tidak memanggil internet.
  final CuacaService? cuacaService;
  final LaporanService? laporanService;

  @override
  Widget build(BuildContext context) {
    final waktu = sekarang ?? DateTime.now();
    return MultiProvider(
      providers: [
        // Tanda ?? berarti: pakai state dari main() bila ada, selain itu
        // buat state di memori (dipakai oleh widget test).
        ChangeNotifierProvider(create: (_) => settings ?? SettingsState()),
        ChangeNotifierProvider(
            create: (_) =>
                perangkat ?? PerangkatState(awal: contohPerangkat(waktu))),
        ChangeNotifierProvider(
            create: (_) => otomasi ?? OtomasiState(awal: contohAturan())),
        ChangeNotifierProvider(
            create: (_) => log ?? LogState(awal: contohLog(waktu))),
        // MonitorState dibuat terakhir karena membutuhkan tiga state di
        // atasnya. context.read di dalam create aman karena ketiganya
        // sudah terpasang lebih dulu di MultiProvider.
        ChangeNotifierProvider(
          create: (context) {
            final monitor = MonitorState(
              perangkat: context.read<PerangkatState>(),
              otomasi: context.read<OtomasiState>(),
              log: context.read<LogState>(),
              sumber: sumberSuhu ?? SimulatorSensor(),
              interval: Duration(
                  seconds: context.read<SettingsState>().intervalDetik),
            );
            if (simulasiOtomatis) monitor.mulai();
            return monitor;
          },
        ),
        // Provider biasa (bukan ChangeNotifier) karena service tidak
        // punya state yang perlu didengarkan.
        if (cuacaService != null)
          Provider<CuacaService>.value(value: cuacaService!),
        if (laporanService != null)
          Provider<LaporanService>.value(value: laporanService!),
      ],
      // Selector: MaterialApp hanya dibangun ulang saat mode tema berubah.
      child: Selector<SettingsState, ThemeMode>(
        selector: (_, s) => s.themeMode,
        builder: (_, themeMode, _) => MaterialApp(
          title: 'SmartRoom',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.terang(),
          darkTheme: AppTheme.gelap(),
          themeMode: themeMode,
          home: const MainShell(),
        ),
      ),
    );
  }
}
