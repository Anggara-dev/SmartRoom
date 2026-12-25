import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/aturan_otomasi.dart';
import '../state/otomasi_state.dart';
import '../state/perangkat_state.dart';
import '../utils/format.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/teks_suhu.dart';
import 'aturan_form_page.dart';

/// Pengaturan set point dan saklar otomasi untuk setiap ruangan.
///
/// Kegunaan: fitur khusus Soal D "pengaturan set point dan saklar
/// otomasi". Perubahan slider dan switch langsung dipakai oleh simulasi
/// pada langkah berikutnya.
class OtomasiPage extends StatelessWidget {
  const OtomasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OtomasiState>(
      builder: (context, state, _) {
        final daftar = state.semua;
        if (daftar.isEmpty) {
          return const KeadaanKosong(
            ikon: Icons.tune,
            judul: 'Belum ada aturan',
            keterangan: 'Tekan tombol + untuk membuat set point ruangan.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 88),
          itemCount: daftar.length,
          itemBuilder: (context, i) => _KartuAturan(aturan: daftar[i]),
        );
      },
    );
  }
}

class _KartuAturan extends StatelessWidget {
  const _KartuAturan({required this.aturan});

  final AturanOtomasi aturan;

  @override
  Widget build(BuildContext context) {
    // select: hanya suhu ruangan ini yang didengarkan.
    final suhu = context.select<PerangkatState, double?>(
        (s) => s.suhuRuangan(aturan.lokasi));
    final teks = Theme.of(context).textTheme;
    final redup = Theme.of(context).colorScheme.onSurfaceVariant;

    return Card(
      key: Key('aturan_${aturan.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(aturan.lokasi,
                          style: teks.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(
                        'Suhu sekarang '
                        '${suhu == null ? '-' : formatSuhu(suhu)}',
                        style: teks.bodySmall?.copyWith(color: redup),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit aturan',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => AturanFormPage(awal: aturan))),
                ),
                Switch(
                  key: Key('switch_otomasi_${aturan.id}'),
                  value: aturan.aktif,
                  onChanged: (v) =>
                      context.read<OtomasiState>().setAktif(aturan.id, v),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Set point diredupkan saat otomasi ruangan ini dimatikan.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 10,
              children: [
                TeksSuhu(aturan.setPoint,
                    ukuran: 38, warna: aturan.aktif ? null : redup),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text('set point',
                      style: teks.bodyMedium?.copyWith(color: redup)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Slider(
              padding: const EdgeInsets.symmetric(vertical: 14),
              key: Key('slider_set_point_${aturan.id}'),
              value: aturan.setPoint,
              min: AturanOtomasi.setPointMin,
              max: AturanOtomasi.setPointMaks,
              // (35 - 16) / 0,5 = 38 langkah, jadi slider bergeser 0,5 °C.
              divisions: 38,
              label: formatSuhu(aturan.setPoint),
              onChanged: (v) =>
                  context.read<OtomasiState>().setSetPoint(aturan.id, v),
            ),
            Text(
              aturan.aktif
                  ? 'Pendingin menyala di atas ${formatSuhu(aturan.setPoint)} '
                      'dan mati pada ${formatSuhu(aturan.batasMati)}.'
                  : 'Otomasi mati: pendingin tidak dikendalikan, '
                      'tetapi suhu tinggi tetap dicatat.',
              style: teks.bodySmall?.copyWith(color: redup),
            ),
          ],
        ),
      ),
    );
  }
}
