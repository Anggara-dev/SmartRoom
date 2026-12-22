import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_kejadian.dart';
import '../state/log_state.dart';
import '../state/monitor_state.dart';
import '../state/otomasi_state.dart';
import '../state/perangkat_state.dart';
import '../utils/format.dart';
import 'suhu_luar_page.dart';

/// Dasbor perangkat realtime: ringkasan, suhu setiap ruangan, dan
/// kejadian terbaru.
///
/// Kegunaan: fitur khusus Soal D "dasbor perangkat realtime". Nilai di
/// halaman ini berubah sendiri setiap langkah simulasi karena memakai
/// context.watch, context.select, dan Consumer.
class DasborPage extends StatelessWidget {
  const DasborPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: const [
        _KartuRingkasan(),
        _KartuSuhuLuar(),
        _JudulBagian('Ruangan'),
        _DaftarRuangan(),
        _JudulBagian('Kejadian terbaru'),
        _LogTerbaru(),
      ],
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(teks, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// Ringkasan jumlah perangkat aktif, aturan aktif, dan status simulasi.
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan();

  @override
  Widget build(BuildContext context) {
    // select: hanya dibangun ulang bila angka yang dipakai berubah, tidak
    // setiap kali suhu sensor berubah.
    final aktif = context.select<PerangkatState, int>((s) => s.jumlahAktif);
    final total = context.select<PerangkatState, int>((s) => s.jumlah);
    final aturanAktif =
        context.select<OtomasiState, int>((s) => s.jumlahAktif);
    final berjalan = context.select<MonitorState, bool>((m) => m.berjalan);
    final terakhir = context.select<MonitorState, DateTime?>((m) => m.terakhir);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Angka(label: 'Perangkat aktif', nilai: '$aktif/$total'),
                _Angka(label: 'Otomasi aktif', nilai: '$aturanAktif'),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(berjalan ? Icons.sensors : Icons.sensors_off, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    berjalan
                        ? 'Simulasi sensor berjalan'
                        : 'Simulasi dihentikan (tekan ▶ di atas)',
                  ),
                ),
                if (terakhir != null)
                  Text(formatJam(terakhir),
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nilai, style: teks.headlineSmall),
          Text(label, style: teks.bodySmall),
        ],
      ),
    );
  }
}

/// Pintasan ke suhu luar ruangan (Open-Meteo, Tahap 3).
class _KartuSuhuLuar extends StatelessWidget {
  const _KartuSuhuLuar();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_outlined),
        title: const Text('Suhu luar ruangan'),
        subtitle: const Text('Pembanding dari Open-Meteo'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SuhuLuarPage())),
      ),
    );
  }
}

/// Satu kartu untuk setiap ruangan.
class _DaftarRuangan extends StatelessWidget {
  const _DaftarRuangan();

  @override
  Widget build(BuildContext context) {
    // watch: daftar ruangan ikut berubah saat perangkat ditambah/dihapus.
    final lokasi = context.watch<PerangkatState>().daftarLokasi;
    if (lokasi.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Belum ada perangkat. Tambahkan di tab Perangkat.'),
      );
    }
    return Column(
      children: [for (final l in lokasi) _KartuRuangan(lokasi: l)],
    );
  }
}

class _KartuRuangan extends StatelessWidget {
  const _KartuRuangan({required this.lokasi});

  final String lokasi;

  @override
  Widget build(BuildContext context) {
    final perangkat = context.watch<PerangkatState>();
    final aturan = context.watch<OtomasiState>().aturanUntuk(lokasi);
    final suhu = perangkat.suhuRuangan(lokasi);
    final menyala = perangkat.pendinginMenyala(lokasi);
    final adaPendingin = perangkat.pendinginDi(lokasi).isNotEmpty;

    final skema = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final terlaluPanas =
        suhu != null && aturan != null && suhu > aturan.setPoint;

    return Card(
      key: Key('ruangan_$lokasi'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lokasi, style: teks.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    aturan == null
                        ? 'Belum ada set point'
                        : 'Set point ${formatSuhu(aturan.setPoint)}',
                    style: teks.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (aturan != null)
                        _Label(
                          ikon: aturan.aktif ? Icons.bolt : Icons.bolt_outlined,
                          teks: aturan.aktif ? 'Otomasi aktif' : 'Manual',
                        ),
                      if (adaPendingin)
                        _Label(
                          ikon: Icons.ac_unit,
                          teks: menyala ? 'AC menyala' : 'AC mati',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              suhu == null ? '-' : formatSuhu(suhu),
              style: teks.headlineSmall?.copyWith(
                color: terlaluPanas ? skema.error : skema.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(ikon, size: 16),
      label: Text(teks),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

/// Tiga log terbaru.
class _LogTerbaru extends StatelessWidget {
  const _LogTerbaru();

  @override
  Widget build(BuildContext context) {
    // Consumer: hanya bagian ini yang dibangun ulang saat log bertambah.
    return Consumer<LogState>(
      builder: (context, state, _) {
        final daftar = state.terbaru(3);
        if (daftar.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada kejadian.'),
          );
        }
        return Column(
          children: [
            for (final log in daftar)
              ListTile(
                dense: true,
                leading: Icon(ikonLog(log.jenis)),
                title: Text(log.pesan),
                subtitle: Text(formatTanggalJam(log.waktu)),
              ),
          ],
        );
      },
    );
  }
}

/// Ikon untuk setiap jenis log; dipakai juga oleh halaman Log.
IconData ikonLog(JenisLog jenis) => switch (jenis) {
      JenisLog.suhuTinggi => Icons.local_fire_department_outlined,
      JenisLog.suhuNormal => Icons.check_circle_outline,
      JenisLog.pendinginNyala => Icons.ac_unit,
      JenisLog.pendinginMati => Icons.power_settings_new,
    };
