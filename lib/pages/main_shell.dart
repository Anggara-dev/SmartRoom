import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/sinkron_service.dart';
import '../state/auth_state.dart';
import '../state/monitor_state.dart';
import '../utils/app_info.dart';
import 'aturan_form_page.dart';
import 'cloud_page.dart';
import 'dasbor_page.dart';
import 'log_page.dart';
import 'otomasi_page.dart';
import 'pengaturan_page.dart';
import 'perangkat_form_page.dart';
import 'perangkat_page.dart';
import 'suhu_luar_page.dart';

/// Kerangka utama: AppBar, Drawer, BottomNavigationBar, dan empat tab.
///
/// Kegunaan: memenuhi syarat navigasi Praktikum 6. Empat fitur utama ada
/// di BottomNavigationBar, sedangkan menu tambahan ada di Drawer.
/// IndexedStack menjaga posisi gulir setiap tab saat berpindah tab.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // setState di sini hanya untuk indeks tab (state lokal tampilan), bukan
  // data bersama; data bersama tetap di Provider.
  int _indeks = 0;

  static const _judul = ['Dasbor', 'Perangkat', 'Otomasi', 'Log Kejadian'];

  void _buka(Widget halaman) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
  }

  /// Keluar akun (Tahap 4): data dikirim ke cloud dulu, lalu dihapus dari
  /// HP agar akun berikutnya di HP ini tidak melihatnya.
  Future<void> _keluar() async {
    final sinkron = context.read<SinkronService?>();
    final auth = context.read<AuthState>();
    await sinkron?.perbaruiJumlahTertunda();
    final sisa = sinkron?.jumlahTertunda ?? 0;
    if (!mounted) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar akun?'),
        content: Text(sisa == 0
            ? 'Data akun sudah tersimpan di cloud dan dimuat lagi saat '
                'masuk berikutnya.'
            : 'Ada $sisa perubahan yang belum tersimpan di cloud. Aplikasi '
                'mencoba mengirimnya dulu; bila HP offline, perubahan itu '
                'hilang dari HP ini.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              key: const Key('konfirmasi_keluar'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    if (sinkron != null) {
      final navigator = Navigator.of(context);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Menyimpan data ke cloud...')),
          ]),
        ),
      );
      await sinkron.akhiri();
      navigator.pop();
    }
    await auth.keluar();
  }

  /// Tombol tambah hanya muncul di tab yang membutuhkannya.
  Widget? _tombolTambah() {
    return switch (_indeks) {
      1 => FloatingActionButton(
          key: const Key('fab_tambah_perangkat'),
          tooltip: 'Tambah perangkat',
          onPressed: () => _buka(const PerangkatFormPage()),
          child: const Icon(Icons.add),
        ),
      2 => FloatingActionButton(
          key: const Key('fab_tambah_aturan'),
          tooltip: 'Tambah aturan',
          onPressed: () => _buka(const AturanFormPage()),
          child: const Icon(Icons.add),
        ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_judul[_indeks]),
        actions: const [_TombolSimulasi()],
      ),
      drawer: _MenuDrawer(onBuka: _buka, onKeluar: _keluar),
      body: IndexedStack(
        index: _indeks,
        children: const [
          DasborPage(),
          PerangkatPage(),
          OtomasiPage(),
          LogPage(),
        ],
      ),
      floatingActionButton: _tombolTambah(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indeks,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _indeks = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined), label: 'Dasbor'),
          BottomNavigationBarItem(
              icon: Icon(Icons.sensors), label: 'Perangkat'),
          BottomNavigationBarItem(
              icon: Icon(Icons.tune), label: 'Otomasi'),
          BottomNavigationBarItem(
              icon: Icon(Icons.history), label: 'Log'),
        ],
      ),
    );
  }
}

/// Tombol play/pause simulasi sensor di AppBar.
class _TombolSimulasi extends StatelessWidget {
  const _TombolSimulasi();

  @override
  Widget build(BuildContext context) {
    // Selector: tombol hanya dibangun ulang saat status berjalan berubah,
    // bukan setiap kali sensor diperbarui.
    return Selector<MonitorState, bool>(
      selector: (_, m) => m.berjalan,
      builder: (context, berjalan, _) => IconButton(
        key: const Key('tombol_simulasi'),
        tooltip: berjalan ? 'Hentikan simulasi' : 'Jalankan simulasi',
        icon: Icon(berjalan ? Icons.pause_circle : Icons.play_circle),
        // read: hanya memanggil aksi, tidak perlu mendengarkan perubahan.
        onPressed: () => context.read<MonitorState>().toggle(),
      ),
    );
  }
}

/// Drawer untuk menu yang jarang dibuka.
class _MenuDrawer extends StatelessWidget {
  const _MenuDrawer({required this.onBuka, required this.onKeluar});

  final void Function(Widget halaman) onBuka;
  final VoidCallback onKeluar;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    // Tahap 4: menu akun hanya ada bila Firebase dipasang.
    final auth = context.read<AuthState?>();
    final sinkron = context.read<SinkronService?>();

    void tutupLaluBuka(Widget halaman) {
      Navigator.of(context).pop(); // tutup drawer dulu
      onBuka(halaman);
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: skema.primaryContainer),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.meeting_room,
                    size: 40, color: skema.onPrimaryContainer),
                const SizedBox(height: 8),
                Text('SmartRoom',
                    style: Theme.of(context).textTheme.titleLarge),
                Text(auth?.pengguna?.email ?? 'Monitoring dan otomasi ruangan',
                    key: const Key('email_drawer'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          ListTile(
            key: const Key('menu_suhu_luar'),
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Suhu Luar Ruangan'),
            onTap: () => tutupLaluBuka(const SuhuLuarPage()),
          ),
          if (sinkron != null)
            ListTile(
              key: const Key('menu_cloud'),
              leading: const Icon(Icons.cloud_sync_outlined),
              title: const Text('Data Cloud'),
              onTap: () => tutupLaluBuka(const CloudPage()),
            ),
          ListTile(
            key: const Key('menu_pengaturan'),
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan'),
            onTap: () => tutupLaluBuka(const PengaturanPage()),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Tentang'),
            onTap: () {
              Navigator.of(context).pop();
              showAboutDialog(
                context: context,
                applicationName: 'SmartRoom',
                applicationVersion: versiAplikasi,
                applicationIcon: const Icon(Icons.meeting_room),
                children: const [
                  Text('Proyek Akhir Pemrograman Mobile, Soal D: '
                      'monitoring suhu dan otomasi pendingin ruangan.'),
                ],
              );
            },
          ),
          if (auth != null)
            ListTile(
              key: const Key('menu_keluar'),
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () {
                Navigator.of(context).pop(); // tutup drawer dulu
                onKeluar();
              },
            ),
        ],
      ),
    );
  }
}
