import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'data/contoh_data.dart';
import 'firebase_options.dart';
import 'pages/main_shell.dart';
import 'services/auth_service.dart';
import 'services/cuaca_service.dart';
import 'services/laporan_service.dart';
import 'services/notifikasi_service.dart';
import 'services/simulator_sensor.dart';
import 'services/sinkron_service.dart';
import 'state/auth_state.dart';
import 'state/log_state.dart';
import 'state/monitor_state.dart';
import 'state/otomasi_state.dart';
import 'state/perangkat_state.dart';
import 'state/settings_state.dart';
import 'storage/app_database.dart';
import 'storage/preferensi_storage.dart';
import 'utils/app_theme.dart';
import 'utils/navigasi.dart';

/// Handler pesan FCM saat aplikasi di background atau sudah ditutup.
///
/// Harus fungsi top-level dengan anotasi vm:entry-point karena dijalankan
/// Android di isolate terpisah. Notifikasinya sendiri ditampilkan Android
/// di status bar; handler ini cukup menyiapkan Firebase dan mencatat log.
@pragma('vm:entry-point')
Future<void> pesanLatarBelakang(RemoteMessage pesan) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM latar belakang: ${pesan.notification?.title}');
}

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

  // Tahap 4: Firebase disiapkan sebelum apa pun. Bila belum dikonfigurasi
  // (flutterfire configure belum dijalankan), tampilkan petunjuknya.
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(FirebaseBelumSiap(galat: e));
    return;
  }
  FirebaseMessaging.onBackgroundMessage(pesanLatarBelakang);

  // Membuka smart_room.db; pada pemasangan pertama file, tabel, dan data
  // contoh dibuat di sini.
  final database = await AppDatabase.buka();
  final preferensi = PreferensiStorage();
  final settings = await SettingsState.muat(preferensi);
  final perangkat = await PerangkatState.muat(database.perangkat);
  final otomasi = await OtomasiState.muat(database.aturan);
  final log = await LogState.muat(database.log);

  // Setiap state dikirim dalam keadaan sudah terisi data dari perangkat.
  // Di aplikasi sungguhan simulasi sensor langsung berjalan agar dasbor
  // terlihat realtime sejak dibuka.
  runApp(SmartRoomApp(
    simulasiOtomatis: true,
    settings: settings,
    perangkat: perangkat,
    otomasi: otomasi,
    log: log,
    // REST API (Tahap 3): hasil GET suhu luar disimpan ke cache SQLite.
    cuacaService: CuacaService(cache: database.cacheCuaca),
    laporanService: LaporanService(),
    // Firebase (Tahap 4): login, sinkron Firestore per akun, dan FCM.
    authService: FirebaseAuthService(),
    sinkronService: SinkronService(
      firestore: FirebaseFirestore.instance,
      database: database,
      preferensi: preferensi,
      perangkat: perangkat,
      otomasi: otomasi,
      log: log,
    ),
    notifikasiService: NotifikasiService(),
  ));
}

/// Layar petunjuk bila Firebase belum dikonfigurasi.
class FirebaseBelumSiap extends StatelessWidget {
  const FirebaseBelumSiap({super.key, required this.galat});

  final Object galat;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.terang(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 64),
                const SizedBox(height: 12),
                const Text('Firebase belum siap',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Jalankan "flutterfire configure" di folder proyek, lalu '
                  'jalankan ulang aplikasi. Langkahnya ada di docs/FIREBASE.md.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text('$galat', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
    this.authService,
    this.sinkronService,
    this.notifikasiService,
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

  /// Firebase (Tahap 4). Bila [authService] null (widget test lama),
  /// aplikasi langsung membuka MainShell tanpa login.
  final AuthService? authService;
  final SinkronService? sinkronService;
  final NotifikasiService? notifikasiService;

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
        if (authService != null) ...[
          Provider<AuthService>.value(value: authService!),
          ChangeNotifierProvider(create: (_) => AuthState(authService!)),
        ],
        if (sinkronService != null)
          ChangeNotifierProvider<SinkronService>.value(value: sinkronService!),
        if (notifikasiService != null)
          Provider<NotifikasiService>.value(value: notifikasiService!),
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
          // Kunci global dipakai handler notifikasi FCM (Tahap 4).
          navigatorKey: kunciNavigator,
          scaffoldMessengerKey: kunciMessenger,
          home: authService == null ? const MainShell() : const AuthGate(),
        ),
      ),
    );
  }
}
