import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/perangkat.dart';
import '../state/perangkat_state.dart';
import '../utils/format.dart';
import '../widgets/ikon_perangkat.dart';
import '../widgets/keadaan_kosong.dart';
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
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
    final nilai = perangkat.isSensor
        ? formatSuhu(perangkat.nilaiTerakhir)
        : 'Setel ${formatSuhu(perangkat.nilaiTerakhir)}';
    return Card(
      child: ListTile(
        key: Key('perangkat_${perangkat.id}'),
        leading: IkonPerangkat(perangkat: perangkat),
        title: Text(perangkat.nama,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${perangkat.lokasi} · ${perangkat.labelStatus}'),
        trailing: Text(nilai),
        // Passing data: object Perangkat dikirim ke halaman detail.
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PerangkatDetailPage(perangkat: perangkat))),
      ),
    );
  }
}
