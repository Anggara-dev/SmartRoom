import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/aturan_otomasi.dart';
import '../state/otomasi_state.dart';
import '../state/perangkat_state.dart';
import '../utils/format.dart';
import '../utils/id_generator.dart';
import '../widgets/teks_suhu.dart';

/// Form tambah atau edit aturan otomasi satu ruangan.
class AturanFormPage extends StatefulWidget {
  const AturanFormPage({super.key, this.awal});

  /// Diisi saat mengedit; null saat menambah aturan baru.
  final AturanOtomasi? awal;

  @override
  State<AturanFormPage> createState() => _AturanFormPageState();
}

class _AturanFormPageState extends State<AturanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _lokasi;
  late double _setPoint;
  late bool _aktif;

  bool get _edit => widget.awal != null;

  @override
  void initState() {
    super.initState();
    _lokasi = TextEditingController(text: widget.awal?.lokasi ?? '');
    _setPoint = widget.awal?.setPoint ?? 27;
    _aktif = widget.awal?.aktif ?? true;
  }

  @override
  void dispose() {
    _lokasi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final state = context.read<OtomasiState>();
    final aturan = AturanOtomasi(
      id: widget.awal?.id ?? buatId(),
      lokasi: _lokasi.text.trim(),
      setPoint: _setPoint,
      aktif: _aktif,
      histeresis: widget.awal?.histeresis ?? 1.0,
    );
    // Ditunggu (await) karena hasil true/false dibutuhkan untuk memilih
    // antara menutup form atau menampilkan pesan.
    final berhasil =
        _edit ? await state.ubah(aturan) : await state.tambah(aturan);
    // Halaman mungkin sudah ditutup selama menunggu penyimpanan.
    if (!mounted) return;
    if (!berhasil) {
      // Satu ruangan hanya boleh punya satu set point.
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${aturan.lokasi} sudah memiliki aturan.')));
      return;
    }
    Navigator.of(context).pop();
  }

  void _hapus() {
    context.read<OtomasiState>().hapus(widget.awal!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Ruangan yang punya perangkat tetapi belum punya aturan ditawarkan
    // sebagai chip.
    final otomasi = context.watch<OtomasiState>();
    final saran = context
        .watch<PerangkatState>()
        .daftarLokasi
        .where((l) => otomasi.aturanUntuk(l) == null)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_edit ? 'Edit Aturan' : 'Tambah Aturan'),
        actions: [
          if (_edit)
            IconButton(
              tooltip: 'Hapus aturan',
              icon: const Icon(Icons.delete_outline),
              onPressed: _hapus,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('field_lokasi_aturan'),
              controller: _lokasi,
              // Batas panjang juga diperiksa Security Rules Firestore.
              maxLength: 40,
              decoration:
                  const InputDecoration(labelText: 'Lokasi (ruangan)'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Lokasi wajib diisi'
                  : null,
            ),
            if (saran.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final l in saran)
                    ActionChip(
                      label: Text(l),
                      onPressed: () => setState(() => _lokasi.text = l),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            Text('Set point', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            TeksSuhu(_setPoint, ukuran: 44),
            const SizedBox(height: 4),
            Slider(
              padding: const EdgeInsets.symmetric(vertical: 14),
              value: _setPoint,
              min: AturanOtomasi.setPointMin,
              max: AturanOtomasi.setPointMaks,
              divisions: 38,
              label: formatSuhu(_setPoint),
              onChanged: (v) => setState(
                  () => _setPoint = OtomasiState.rapikanSetPoint(v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Otomasi aktif'),
              subtitle: const Text(
                  'Pendingin dinyalakan otomatis saat suhu melampaui '
                  'set point'),
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('tombol_simpan_aturan'),
              onPressed: _simpan,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
