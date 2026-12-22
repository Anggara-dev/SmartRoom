import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/perangkat.dart';
import '../state/perangkat_state.dart';
import '../utils/format.dart';
import '../widgets/ikon_perangkat.dart';
import 'perangkat_form_page.dart';

/// Detail satu perangkat.
///
/// Kegunaan: contoh passing data berupa object model antar halaman
/// (syarat Praktikum 6). Object [perangkat] diterima lewat konstruktor
/// dari halaman daftar.
class PerangkatDetailPage extends StatelessWidget {
  const PerangkatDetailPage({super.key, required this.perangkat});

  /// Perangkat yang dikirim dari halaman sebelumnya.
  final Perangkat perangkat;

  @override
  Widget build(BuildContext context) {
    // select: ambil versi terbaru perangkat ini saja, karena nilainya
    // berubah setiap langkah simulasi. Halaman hanya dibangun ulang bila
    // perangkat ini yang berubah, bukan perangkat lain.
    final terbaru = context.select<PerangkatState, Perangkat?>(
            (s) => s.cari(perangkat.id)) ??
        perangkat;
    final teks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Perangkat'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PerangkatFormPage(awal: terbaru))),
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _hapus(context, terbaru),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: IkonPerangkat(perangkat: terbaru, ukuran: 40)),
          const SizedBox(height: 12),
          Text(terbaru.nama,
              textAlign: TextAlign.center, style: teks.titleLarge),
          const SizedBox(height: 4),
          Text(
            terbaru.isSensor
                ? formatSuhu(terbaru.nilaiTerakhir)
                : 'Setelan ${formatSuhu(terbaru.nilaiTerakhir)}',
            key: const Key('nilai_perangkat'),
            textAlign: TextAlign.center,
            style: teks.displaySmall,
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Jenis'),
                  subtitle: Text(terbaru.jenis.label),
                ),
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: const Text('Lokasi'),
                  subtitle: Text(terbaru.lokasi),
                ),
                ListTile(
                  leading: const Icon(Icons.update),
                  title: const Text('Diperbarui'),
                  subtitle: Text(formatTanggalJam(terbaru.diperbarui)),
                ),
                SwitchListTile(
                  key: const Key('switch_status_perangkat'),
                  secondary: const Icon(Icons.power_settings_new),
                  title: const Text('Status'),
                  subtitle: Text(terbaru.labelStatus),
                  value: terbaru.aktif,
                  onChanged: (_) =>
                      context.read<PerangkatState>().toggleAktif(terbaru.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _hapus(BuildContext context, Perangkat p) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus perangkat?'),
        content: Text('${p.nama} akan dihapus dari ${p.lokasi}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ya != true || !context.mounted) return;
    final pesan = ScaffoldMessenger.of(context);
    context.read<PerangkatState>().hapus(p.id);
    Navigator.of(context).pop();
    pesan.showSnackBar(const SnackBar(content: Text('Perangkat dihapus')));
  }
}
