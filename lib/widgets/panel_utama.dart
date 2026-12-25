import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

/// Panel sorotan dengan warna kebalikan dari halaman: hitam di mode
/// terang, krem di mode gelap.
///
/// Kegunaan: menampung satu informasi terpenting di sebuah halaman
/// (ringkasan dasbor, suhu luar, nilai perangkat) agar terbaca lebih dulu.
/// Teks dan ikon di dalamnya otomatis memakai warna yang kontras.
class PanelUtama extends StatelessWidget {
  const PanelUtama({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: skema.inverseSurface,
        borderRadius: BorderRadius.circular(AppTheme.sudutKartu),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: skema.onInverseSurface),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: skema.onInverseSurface),
          child: child,
        ),
      ),
    );
  }
}
