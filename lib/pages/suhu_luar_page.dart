import 'package:flutter/material.dart';

import '../widgets/keadaan_kosong.dart';

/// Suhu luar ruangan dari Open-Meteo sebagai pembanding suhu ruangan.
///
/// Tahap 1: kerangka halaman.
/// Tahap 3: GET https://api.open-meteo.com/v1/forecast lewat
/// CuacaService dengan FutureBuilder (loading, error, kosong, timeout).
class SuhuLuarPage extends StatelessWidget {
  const SuhuLuarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suhu Luar Ruangan')),
      body: const KeadaanKosong(
        ikon: Icons.cloud_outlined,
        judul: 'Segera hadir',
        keterangan: 'Suhu luar dari api.open-meteo.com akan ditampilkan '
            'di sini pada Tahap 3.',
      ),
    );
  }
}
