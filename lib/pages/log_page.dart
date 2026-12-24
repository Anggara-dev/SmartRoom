import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_kejadian.dart';
import '../services/api_exception.dart';
import '../services/laporan_service.dart';
import '../state/log_state.dart';
import '../utils/format.dart';
import '../widgets/keadaan_kosong.dart';
import 'dasbor_page.dart';

/// Riwayat kejadian dengan filter per jenis.
///
/// Kegunaan: fitur khusus Soal D "log kejadian saat suhu melampaui set
/// point". Log terbaru selalu di atas. Kejadian suhu tinggi dapat
/// dilaporkan ke server dengan tombol "Kirim laporan" (POST, Tahap 3).
class LogPage extends StatelessWidget {
  const LogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _FilterJenis(),
        Expanded(child: _DaftarLog()),
      ],
    );
  }
}

class _FilterJenis extends StatelessWidget {
  const _FilterJenis();

  @override
  Widget build(BuildContext context) {
    // Selector: chip hanya dibangun ulang saat filter berubah, bukan
    // setiap kali log baru masuk.
    return Selector<LogState, JenisLog?>(
      selector: (_, s) => s.filter,
      builder: (context, filter, _) {
        void pilih(JenisLog? j) => context.read<LogState>().setFilter(j);
        return SizedBox(
          height: 52,
          child: Row(
            children: [
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: filter == null,
                        onSelected: (_) => pilih(null),
                      ),
                    ),
                    for (final j in JenisLog.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(j.label),
                          selected: filter == j,
                          onSelected: (_) => pilih(j),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('tombol_hapus_log'),
                tooltip: 'Hapus semua log',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () => _konfirmasiHapus(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _konfirmasiHapus(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua log?'),
        content: const Text('Riwayat kejadian akan dikosongkan.'),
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
    if (ya == true && context.mounted) {
      context.read<LogState>().hapusSemua();
    }
  }
}

class _DaftarLog extends StatelessWidget {
  const _DaftarLog();

  @override
  Widget build(BuildContext context) {
    final daftar = context.watch<LogState>().tampil;
    // Null bila LaporanService tidak dipasang (widget test tanpa API).
    final laporan = context.read<LaporanService?>();
    if (daftar.isEmpty) {
      return const KeadaanKosong(
        ikon: Icons.history,
        judul: 'Belum ada kejadian',
        keterangan: 'Kejadian muncul saat suhu melewati set point atau '
            'pendingin berubah status.',
      );
    }
    final skema = Theme.of(context).colorScheme;
    return ListView.separated(
      itemCount: daftar.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final log = daftar[i];
        final penting = log.jenis == JenisLog.suhuTinggi;
        return ListTile(
          leading: Icon(ikonLog(log.jenis),
              color: penting ? skema.error : skema.primary),
          title: Text(log.pesan),
          subtitle: Text('${log.lokasi} · ${formatTanggalJam(log.waktu)}'),
          trailing: penting && laporan != null
              ? _TombolLaporan(log: log, laporan: laporan)
              : null,
        );
      },
    );
  }
}

/// Tombol "Kirim laporan" pada log suhu tinggi.
///
/// StatefulWidget karena status "sedang mengirim" hanya milik tombol ini
/// (state lokal), sedangkan status terkirim disimpan di LogState/SQLite.
class _TombolLaporan extends StatefulWidget {
  const _TombolLaporan({required this.log, required this.laporan});

  final LogKejadian log;
  final LaporanService laporan;

  @override
  State<_TombolLaporan> createState() => _TombolLaporanState();
}

class _TombolLaporanState extends State<_TombolLaporan> {
  bool _mengirim = false;

  Future<void> _kirim() async {
    // Diambil sebelum await karena context tidak boleh dipakai setelah
    // jeda async tanpa pemeriksaan mounted.
    final messenger = ScaffoldMessenger.of(context);
    final logState = context.read<LogState>();
    setState(() => _mengirim = true);
    String pesan;
    try {
      final id = await widget.laporan.kirim(widget.log);
      await logState.tandaiTerkirim(widget.log.id);
      pesan = 'Laporan terkirim ke server (id $id).';
    } on ApiException catch (e) {
      pesan = '${e.pesan} Laporan belum terkirim.';
    }
    if (mounted) setState(() => _mengirim = false);
    messenger.showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.log.terkirim) {
      return Tooltip(
        message: 'Sudah dilaporkan',
        child: Icon(Icons.cloud_done_outlined,
            key: Key('terkirim_${widget.log.id}'),
            color: Theme.of(context).colorScheme.outline),
      );
    }
    if (_mengirim) {
      return const SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return IconButton(
      key: Key('kirim_laporan_${widget.log.id}'),
      tooltip: 'Kirim laporan',
      icon: const Icon(Icons.send_outlined),
      onPressed: _kirim,
    );
  }
}
