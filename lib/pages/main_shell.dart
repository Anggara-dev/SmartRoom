import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/sinkron_service.dart';
import '../state/auth_state.dart';
import '../state/monitor_state.dart';
import '../utils/app_info.dart';
import '../widgets/logo_smartroom.dart';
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
      bottomNavigationBar: DecoratedBox(
        // Garis tipis memisahkan bilah navigasi dari isi halaman.
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _indeks,
          type: BottomNavigationBarType.fixed,
          onTap: (i) => setState(() => _indeks = i),
          items: const [
            BottomNavigationBarItem(
                icon: _IkonTab(Icons.dashboard_outlined),
                activeIcon: _IkonTab(Icons.dashboard, aktif: true),
                label: 'Dasbor'),
            BottomNavigationBarItem(
                icon: _IkonTab(Icons.sensors),
                activeIcon: _IkonTab(Icons.sensors, aktif: true),
                label: 'Perangkat'),
            BottomNavigationBarItem(
                icon: _IkonTab(Icons.tune),
                activeIcon: _IkonTab(Icons.tune, aktif: true),
                label: 'Otomasi'),
            BottomNavigationBarItem(
                icon: _IkonTab(Icons.history),
                activeIcon: _IkonTab(Icons.history, aktif: true),
                label: 'Log'),
          ],
        ),
      ),
    );
  }
}

/// Ikon tab; tab yang sedang dibuka diberi latar berwarna.
class _IkonTab extends StatelessWidget {
  const _IkonTab(this.ikon, {this.aktif = false});

  final IconData ikon;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      decoration: aktif
          ? BoxDecoration(
              color: skema.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            )
          : null,
      child: Icon(ikon,
          color: aktif ? skema.onSecondaryContainer : null),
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
      builder: (context, berjalan, _) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Tooltip(
          message: berjalan ? 'Hentikan simulasi' : 'Jalankan simulasi',
          child: FilledButton.tonalIcon(
            key: const Key('tombol_simulasi'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            icon: Icon(berjalan ? Icons.pause : Icons.play_arrow, size: 18),
            label: const Text('Simulasi'),
            // read: hanya memanggil aksi, tidak mendengarkan perubahan.
            onPressed: () => context.read<MonitorState>().toggle(),
          ),
        ),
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
          // Bukan DrawerHeader karena tingginya tetap, sehingga isinya
          // meluber saat pengguna memperbesar huruf di HP.
          Container(
            color: skema.inverseSurface,
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.paddingOf(context).top + 28, 16, 20),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: skema.onInverseSurface),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LogoSmartRoom(ukuran: 52),
                  const SizedBox(height: 10),
                  const Text('SmartRoom',
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                  Text(
                      auth?.pengguna?.email ??
                          'Monitoring dan otomasi ruangan',
                      key: const Key('email_drawer'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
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
