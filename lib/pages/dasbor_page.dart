import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/log_state.dart';
import '../state/monitor_state.dart';
import '../state/otomasi_state.dart';
import '../state/perangkat_state.dart';
import '../utils/app_theme.dart';
import '../utils/format.dart';
import '../widgets/baris_log.dart';
import '../widgets/judul_bagian.dart';
import '../widgets/panel_utama.dart';
import '../widgets/skala_suhu.dart';
import '../widgets/teks_suhu.dart';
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
      padding: const EdgeInsets.only(bottom: 24),
      children: const [
        _PanelRingkasan(),
        JudulBagian('Ruangan'),
        _DaftarRuangan(),
        _KartuSuhuLuar(),
        JudulBagian('Kejadian terbaru'),
        _LogTerbaru(),
      ],
    );
  }
}

/// Panel ringkasan: kondisi ruangan, jumlah perangkat dan aturan aktif,
/// serta status simulasi.
class _PanelRingkasan extends StatelessWidget {
  const _PanelRingkasan();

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

    final skema = Theme.of(context).colorScheme;
    return PanelUtama(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KondisiRuangan(),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Angka(label: 'Perangkat aktif', nilai: '$aktif/$total'),
              _Angka(label: 'Otomasi aktif', nilai: '$aturanAktif'),
            ],
          ),
          Divider(
              height: 28,
              color: skema.onInverseSurface.withValues(alpha: 0.2)),
          Row(
            children: [
              Icon(berjalan ? Icons.sensors : Icons.sensors_off, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(berjalan
                    ? 'Simulasi sensor berjalan'
                    : 'Simulasi sensor berhenti'),
              ),
              if (terakhir != null) Text(formatJam(terakhir)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kalimat utama dasbor: berapa ruangan yang suhunya melewati set point,
/// dan ruangan mana yang paling jauh melewatinya.
class _KondisiRuangan extends StatelessWidget {
  const _KondisiRuangan();

  @override
  Widget build(BuildContext context) {
    // watch: kalimat ini memang harus mengikuti setiap perubahan suhu.
    final perangkat = context.watch<PerangkatState>();
    final otomasi = context.watch<OtomasiState>();

    var dipantau = 0;
    var terlaluPanas = 0;
    String? lokasiTerpanas;
    double? selisihTerbesar;
    for (final lokasi in perangkat.daftarLokasi) {
      final suhu = perangkat.suhuRuangan(lokasi);
      final aturan = otomasi.aturanUntuk(lokasi);
      if (suhu == null || aturan == null) continue;
      dipantau++;
      final selisih = suhu - aturan.setPoint;
      if (selisih > 0) terlaluPanas++;
      if (selisihTerbesar == null || selisih > selisihTerbesar) {
        selisihTerbesar = selisih;
        lokasiTerpanas = lokasi;
      }
    }

    final judul = switch ((dipantau, terlaluPanas)) {
      (0, _) => 'Belum ada ruangan yang dipantau',
      (_, 0) => 'Semua ruangan dalam batas',
      _ => '$terlaluPanas ruangan terlalu panas',
    };
    final keterangan = selisihTerbesar == null
        ? 'Tambahkan sensor dan set point ruangan.'
        : '$lokasiTerpanas ${_teksSelisih(selisihTerbesar)}';
    final skema = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(
              fontSize: 24, height: 1.2, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          keterangan,
          style: TextStyle(
            color: terlaluPanas > 0 ? AppTheme.peringatanDiPanel(skema) : null,
          ),
        ),
      ],
    );
  }
}

/// Jarak suhu dari set point, misalnya "1,6 °C di atas set point".
String _teksSelisih(double selisih) {
  final jarak = formatSuhu(selisih.abs());
  if (jarak == formatSuhu(0)) return 'tepat di set point';
  return '$jarak di ${selisih > 0 ? 'atas' : 'bawah'} set point';
}

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nilai,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          Text(label, style: const TextStyle(fontSize: 13)),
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
        padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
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
    final keterangan = suhu == null
        ? 'Tidak ada sensor online'
        : aturan == null
            ? 'Belum ada set point'
            : _teksSelisih(suhu - aturan.setPoint);

    return Card(
      key: Key('ruangan_$lokasi'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lokasi,
                          style: teks.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        keterangan,
                        style: teks.bodySmall?.copyWith(
                          color: terlaluPanas
                              ? skema.error
                              : skema.onSurfaceVariant,
                          fontWeight: terlaluPanas ? FontWeight.w600 : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                TeksSuhu(suhu,
                    ukuran: 34, warna: terlaluPanas ? skema.error : null),
              ],
            ),
            if (suhu != null && aturan != null) ...[
              const SizedBox(height: 14),
              SkalaSuhu(suhu: suhu, setPoint: aturan.setPoint),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                if (aturan != null)
                  _Info(
                    ikon: Icons.flag_outlined,
                    teks: 'Set point ${formatSuhu(aturan.setPoint)}',
                  ),
                if (adaPendingin)
                  _Info(
                    ikon: Icons.ac_unit,
                    teks: menyala ? 'AC menyala' : 'AC mati',
                  ),
                if (aturan != null)
                  _Info(
                    ikon: aturan.aktif ? Icons.bolt : Icons.touch_app_outlined,
                    teks: aturan.aktif ? 'Otomatis' : 'Manual',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Keterangan kecil berikon di bagian bawah kartu ruangan.
class _Info extends StatelessWidget {
  const _Info({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 16, color: warna),
        const SizedBox(width: 4),
        Text(teks, style: tema.textTheme.bodySmall?.copyWith(color: warna)),
      ],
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
            padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text('Belum ada kejadian.'),
          );
        }
        return Card(
          child: Column(
            children: [
              for (final (i, log) in daftar.indexed) ...[
                if (i > 0) const Divider(indent: 72),
                BarisLog(log: log),
              ],
            ],
          ),
        );
      },
    );
  }
}
