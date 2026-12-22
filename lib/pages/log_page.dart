import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_kejadian.dart';
import '../state/log_state.dart';
import '../utils/format.dart';
import '../widgets/keadaan_kosong.dart';
import 'dasbor_page.dart';

/// Riwayat kejadian dengan filter per jenis.
///
/// Kegunaan: fitur khusus Soal D "log kejadian saat suhu melampaui set
/// point". Log terbaru selalu di atas.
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
        );
      },
    );
  }
}
