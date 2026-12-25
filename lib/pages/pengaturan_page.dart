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
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Card(
            child: SwitchListTile(
              key: const Key('switch_mode_gelap'),
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Mode gelap'),
              subtitle: const Text('Ubah tema terang atau gelap'),
              value: settings.modeGelap,
              onChanged: (v) => context.read<SettingsState>().setModeGelap(v),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Interval simulasi sensor',
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (final d in SettingsState.pilihanInterval)
                        ButtonSegment(value: d, label: Text('$d detik')),
                    ],
                    selected: {settings.intervalDetik},
                    onSelectionChanged: (pilihan) {
                      final detik = pilihan.first;
                      // Dua state diperbarui: SettingsState menyimpan
                      // pilihan, MonitorState memakai interval baru untuk
                      // timernya.
                      context.read<SettingsState>().setIntervalDetik(detik);
                      context
                          .read<MonitorState>()
                          .aturInterval(Duration(seconds: detik));
                    },
                  ),
                ],
              ),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Versi aplikasi'),
              subtitle: Text(versiAplikasi),
            ),
          ),
        ],
      ),
    );
  }
}
