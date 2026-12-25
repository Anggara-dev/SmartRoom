import 'package:flutter/material.dart';

import '../utils/format.dart';

/// Angka suhu besar dengan satuan °C yang lebih kecil.
///
/// Kegunaan: suhu adalah informasi utama aplikasi, jadi tampil seragam di
/// dasbor, daftar perangkat, detail, otomasi, dan suhu luar. Angka
/// memakai lebar tetap (tabular) supaya tidak bergeser saat simulasi
/// memperbarui nilainya.
class TeksSuhu extends StatelessWidget {
  const TeksSuhu(this.suhu, {super.key, required this.ukuran, this.warna});

  /// Null bila tidak ada sensor yang online.
  final double? suhu;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    // formatSuhu menghasilkan "27,5 °C"; angkanya dipisah dari satuan.
    final bagian = suhu == null ? const ['-'] : formatSuhu(suhu!).split(' ');
    // scaleDown: angka mengecil, bukan terpotong, bila ruangnya sempit
    // atau pengguna memperbesar huruf di HP.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          text: bagian.first,
          children: [
            if (bagian.length > 1)
              TextSpan(
                text: ' ${bagian[1]}',
                style: TextStyle(
                    fontSize: ukuran * 0.5, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: warna,
          fontSize: ukuran,
          height: 1.1,
          letterSpacing: ukuran * -0.02,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
