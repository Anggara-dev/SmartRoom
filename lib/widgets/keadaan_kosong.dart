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
            CircleAvatar(
              radius: 40,
              backgroundColor: tema.colorScheme.surfaceContainerLow,
              child: Icon(ikon, size: 36, color: tema.colorScheme.onSurface),
            ),
            const SizedBox(height: 16),
            Text(judul,
                textAlign: TextAlign.center,
                style: tema.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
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
