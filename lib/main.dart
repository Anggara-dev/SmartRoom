import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/contoh_data.dart';
import 'pages/main_shell.dart';
import 'services/simulator_sensor.dart';
import 'state/log_state.dart';
import 'state/monitor_state.dart';
import 'state/otomasi_state.dart';
import 'state/perangkat_state.dart';
import 'state/settings_state.dart';
import 'utils/app_theme.dart';

void main() {
  // Di aplikasi sungguhan simulasi sensor langsung berjalan agar dasbor
  // terlihat realtime sejak dibuka.
  runApp(const SmartRoomApp(simulasiOtomatis: true));
}

/// Akar aplikasi: seluruh state Provider dipasang di atas MaterialApp.
class SmartRoomApp extends StatelessWidget {
  const SmartRoomApp({
    super.key,
    this.simulasiOtomatis = false,
    this.sumberSuhu,
    this.sekarang,
  });

  /// True: simulasi langsung berjalan. Bawaan false agar widget test
  /// tidak terganggu timer yang terus berjalan.
  final bool simulasiOtomatis;

  /// Sumber suhu; dapat diganti sumber palsu saat pengujian.
  final SumberSuhu? sumberSuhu;

  /// Waktu acuan data contoh; dapat diisi saat pengujian.
  final DateTime? sekarang;

  @override
  Widget build(BuildContext context) {
    final waktu = sekarang ?? DateTime.now();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsState()),
        ChangeNotifierProvider(
            create: (_) => PerangkatState(awal: contohPerangkat(waktu))),
        ChangeNotifierProvider(
            create: (_) => OtomasiState(awal: contohAturan())),
        ChangeNotifierProvider(
            create: (_) => LogState(awal: contohLog(waktu))),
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
