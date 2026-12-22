import 'package:flutter/material.dart';

/// Tampilan saat daftar belum berisi data.
///
/// Kegunaan: dipakai ulang oleh beberapa halaman agar pesan "kosong"
/// seragam, dan pengguna tahu apa yang harus dilakukan berikutnya.
class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.judul,
    required this.keterangan,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 64, color: tema.colorScheme.outline),
            const SizedBox(height: 12),
            Text(judul, style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              keterangan,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium
                  ?.copyWith(color: tema.colorScheme.outline),
            ),
          ],
        ),
      ),
    );
  }
}
