import 'package:flutter/material.dart';

/// Judul kelompok isi di dalam halaman, misalnya "Ruangan".
class JudulBagian extends StatelessWidget {
  const JudulBagian(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Text(teks,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}
