import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/perangkat.dart';
import '../state/perangkat_state.dart';
import '../widgets/ikon_perangkat.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/teks_suhu.dart';
import 'perangkat_detail_page.dart';

/// Daftar semua perangkat dengan filter per ruangan.
class PerangkatPage extends StatelessWidget {
  const PerangkatPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _FilterLokasi(),
        Expanded(child: _DaftarPerangkat()),
      ],
    );
  }
}

/// Chip "Semua" dan satu chip untuk setiap ruangan.
class _FilterLokasi extends StatelessWidget {
  const _FilterLokasi();

  @override
  Widget build(BuildContext context) {
    return Consumer<PerangkatState>(
      builder: (context, state, _) {
        final lokasi = state.daftarLokasi;
        if (lokasi.isEmpty) return const SizedBox.shrink();

        void pilih(String? l) =>
            context.read<PerangkatState>().setFilterLokasi(l);

        return SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  key: const Key('filter_lokasi_semua'),
                  label: const Text('Semua'),
                  selected: state.filterLokasi == null,
                  onSelected: (_) => pilih(null),
                ),
              ),
              for (final l in lokasi)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(l),
                    selected: state.filterLokasi == l,
                    onSelected: (_) => pilih(l),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DaftarPerangkat extends StatelessWidget {
  const _DaftarPerangkat();

  @override
  Widget build(BuildContext context) {
    final daftar = context.watch<PerangkatState>().tampil;
    if (daftar.isEmpty) {
      return const KeadaanKosong(
        ikon: Icons.sensors_off,
        judul: 'Belum ada perangkat',
        keterangan: 'Tekan tombol + untuk menambah sensor atau pendingin.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: daftar.length,
      itemBuilder: (context, i) => _KartuPerangkat(perangkat: daftar[i]),
    );
  }
}

class _KartuPerangkat extends StatelessWidget {
  const _KartuPerangkat({required this.perangkat});

  final Perangkat perangkat;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final redup = tema.colorScheme.onSurfaceVariant;
    return Card(
      child: InkWell(
        key: Key('perangkat_${perangkat.id}'),
        // Passing data: object Perangkat dikirim ke halaman detail.
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PerangkatDetailPage(perangkat: perangkat))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IkonPerangkat(perangkat: perangkat, ukuran: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(perangkat.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${perangkat.lokasi} · ${perangkat.labelStatus}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall
                            ?.copyWith(color: redup)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Perangkat yang mati atau offline ditampilkan redup.
                  TeksSuhu(perangkat.nilaiTerakhir,
                      ukuran: 22, warna: perangkat.aktif ? null : redup),
                  // Nilai pendingin adalah setelan, bukan suhu terbaca.
                  if (!perangkat.isSensor)
                    Text('setelan',
                        style: tema.textTheme.bodySmall
                            ?.copyWith(color: redup)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
