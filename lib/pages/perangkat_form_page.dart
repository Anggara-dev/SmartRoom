import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/perangkat.dart';
import '../state/perangkat_state.dart';
import '../utils/id_generator.dart';

/// Form tambah atau edit perangkat.
///
/// Kegunaan: satu halaman untuk dua keperluan. Bila [awal] diisi, form
/// dibuka dalam mode edit dengan isian perangkat tersebut.
class PerangkatFormPage extends StatefulWidget {
  const PerangkatFormPage({super.key, this.awal});

  final Perangkat? awal;

  @override
  State<PerangkatFormPage> createState() => _PerangkatFormPageState();
}

class _PerangkatFormPageState extends State<PerangkatFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _lokasi;
  late final TextEditingController _nilai;
  late JenisPerangkat _jenis;
  late bool _aktif;

  bool get _edit => widget.awal != null;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    _nama = TextEditingController(text: a?.nama ?? '');
    _lokasi = TextEditingController(text: a?.lokasi ?? '');
    _nilai = TextEditingController(
        text: (a?.nilaiTerakhir ?? 26).toStringAsFixed(1));
    _jenis = a?.jenis ?? JenisPerangkat.sensorSuhu;
    _aktif = a?.aktif ?? true;
  }

  // Controller wajib dibuang agar tidak terjadi kebocoran memori.
  @override
  void dispose() {
    _nama.dispose();
    _lokasi.dispose();
    _nilai.dispose();
    super.dispose();
  }

  /// Menerima koma atau titik sebagai pemisah desimal.
  double? _bacaAngka(String teks) =>
      double.tryParse(teks.trim().replaceAll(',', '.'));

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    final state = context.read<PerangkatState>();
    final perangkat = Perangkat(
      id: widget.awal?.id ?? buatId(),
      nama: _nama.text.trim(),
      lokasi: _lokasi.text.trim(),
      jenis: _jenis,
      nilaiTerakhir: _bacaAngka(_nilai.text)!,
      aktif: _aktif,
      diperbarui: DateTime.now(),
    );
    _edit ? state.ubah(perangkat) : state.tambah(perangkat);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Lokasi yang sudah ada ditawarkan sebagai chip agar penulisan nama
    // ruangan konsisten (satu ruangan = satu nama).
    final lokasiAda = context.watch<PerangkatState>().daftarLokasi;
    final isSensor = _jenis == JenisPerangkat.sensorSuhu;

    return Scaffold(
      appBar:
          AppBar(title: Text(_edit ? 'Edit Perangkat' : 'Tambah Perangkat')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<JenisPerangkat>(
              segments: const [
                ButtonSegment(
                    value: JenisPerangkat.sensorSuhu,
                    icon: Icon(Icons.thermostat),
                    label: Text('Sensor')),
                ButtonSegment(
                    value: JenisPerangkat.pendingin,
                    icon: Icon(Icons.ac_unit),
                    label: Text('Pendingin')),
              ],
              selected: {_jenis},
              onSelectionChanged: (pilihan) =>
                  setState(() => _jenis = pilihan.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('field_nama_perangkat'),
              controller: _nama,
              // Batas panjang juga diperiksa Security Rules Firestore.
              maxLength: 40,
              decoration: const InputDecoration(
                  labelText: 'Nama perangkat', border: OutlineInputBorder()),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('field_lokasi_perangkat'),
              controller: _lokasi,
              maxLength: 40,
              decoration: const InputDecoration(
                  labelText: 'Lokasi (ruangan)', border: OutlineInputBorder()),
              textInputAction: TextInputAction.next,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Lokasi wajib diisi'
                  : null,
            ),
            if (lokasiAda.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final l in lokasiAda)
                    ActionChip(
                      label: Text(l),
                      onPressed: () => setState(() => _lokasi.text = l),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('field_nilai_perangkat'),
              controller: _nilai,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText:
                    isSensor ? 'Suhu awal (°C)' : 'Suhu setelan AC (°C)',
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final n = _bacaAngka(v ?? '');
                if (n == null) return 'Masukkan angka, misalnya 26,5';
                if (n < 10 || n > 40) return 'Suhu harus antara 10 dan 40 °C';
                return null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(isSensor ? 'Sensor online' : 'Pendingin menyala'),
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('tombol_simpan_perangkat'),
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
