import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/monitor_state.dart';
import '../state/settings_state.dart';
import '../utils/app_info.dart';

/// Pengaturan tampilan dan simulasi.
class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: switch dan pilihan interval mengikuti nilai di SettingsState.
    final settings = context.watch<SettingsState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            key: const Key('switch_mode_gelap'),
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Mode gelap'),
            subtitle: const Text('Ubah tema terang atau gelap'),
            value: settings.modeGelap,
            onChanged: (v) => context.read<SettingsState>().setModeGelap(v),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Interval simulasi sensor'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<int>(
                segments: [
                  for (final d in SettingsState.pilihanInterval)
                    ButtonSegment(value: d, label: Text('$d detik')),
                ],
                selected: {settings.intervalDetik},
                onSelectionChanged: (pilihan) {
                  final detik = pilihan.first;
                  // Dua state diperbarui: SettingsState menyimpan pilihan,
                  // MonitorState memakai interval baru untuk timernya.
                  context.read<SettingsState>().setIntervalDetik(detik);
                  context
                      .read<MonitorState>()
                      .aturInterval(Duration(seconds: detik));
                },
              ),
            ),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Versi aplikasi'),
            subtitle: Text(versiAplikasi),
          ),
        ],
      ),
    );
  }
}
