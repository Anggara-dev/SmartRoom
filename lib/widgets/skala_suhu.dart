import 'dart:math';

import 'package:flutter/material.dart';

import '../models/aturan_otomasi.dart';
import '../utils/app_theme.dart';

/// Skala suhu mendatar dengan penanda set point.
///
/// Kegunaan: memperlihatkan seberapa jauh suhu ruangan dari set point tanpa
/// membaca angka. Panjang isi = suhu sekarang, garis tegak = set point, dan
/// bagian yang melewati set point berwarna merah. Rentangnya 16 sampai
/// 35 °C, sama dengan rentang set point di halaman Otomasi.
class SkalaSuhu extends StatelessWidget {
  const SkalaSuhu({
    super.key,
    required this.suhu,
    required this.setPoint,
    this.diPanel = false,
  });

  final double suhu;
  final double setPoint;

  /// True bila diletakkan di dalam PanelUtama (warna dibalik).
  final bool diPanel;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final isi = diPanel ? skema.onInverseSurface : skema.primary;
    // Isi bergerak halus saat simulasi memperbarui suhu, kecuali pengguna
    // mematikan animasi di pengaturan HP.
    final durasi = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 400);
    // Angkanya sudah tertulis di dekat skala, jadi pembaca layar
    // tidak perlu membacanya dua kali.
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: suhu),
        duration: durasi,
        curve: Curves.easeOutCubic,
        builder: (context, nilai, _) => CustomPaint(
          size: const Size(double.infinity, 20),
          painter: _PelukisSkala(
            suhu: nilai,
            setPoint: setPoint,
            warnaIsi: isi,
            warnaLewat: diPanel
                ? AppTheme.peringatanDiPanel(skema)
                : skema.error,
            warnaJalur:
                diPanel ? isi.withValues(alpha: 0.25) : skema.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _PelukisSkala extends CustomPainter {
  const _PelukisSkala({
    required this.suhu,
    required this.setPoint,
    required this.warnaIsi,
    required this.warnaLewat,
    required this.warnaJalur,
  });

  final double suhu;
  final double setPoint;
  final Color warnaIsi;
  final Color warnaLewat;
  final Color warnaJalur;

  static const double _tebal = 8;
  static const double _lebarPenanda = 3;
  static const double _jarak = 3; // celah di kiri dan kanan penanda

  @override
  void paint(Canvas canvas, Size size) {
    // Mengubah suhu menjadi posisi mendatar di dalam skala.
    double posisi(double celsius) {
      final bagian = (celsius - AturanOtomasi.setPointMin) /
          (AturanOtomasi.setPointMaks - AturanOtomasi.setPointMin);
      return bagian.clamp(0.0, 1.0) * size.width;
    }

    final atas = (size.height - _tebal) / 2;
    void batang(double dari, double sampai, Color warna) {
      if (sampai - dari < 1) return;
      canvas.drawRRect(
        RRect.fromLTRBR(
            dari, atas, sampai, atas + _tebal, const Radius.circular(3)),
        Paint()..color = warna,
      );
    }

    final penanda = posisi(setPoint)
        .clamp(_lebarPenanda / 2, size.width - _lebarPenanda / 2);
    final kiri = penanda - _lebarPenanda / 2 - _jarak;
    final kanan = penanda + _lebarPenanda / 2 + _jarak;
    final sekarang = posisi(suhu);

    // Jalur kosong, lalu isi sampai set point, lalu kelebihannya.
    batang(0, kiri, warnaJalur);
    batang(kanan, size.width, warnaJalur);
    batang(0, min(sekarang, kiri), warnaIsi);
    batang(kanan, sekarang, warnaLewat);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(penanda, size.height / 2),
          width: _lebarPenanda,
          height: size.height,
        ),
        const Radius.circular(_lebarPenanda / 2),
      ),
      Paint()..color = warnaIsi,
    );
  }

  @override
  bool shouldRepaint(_PelukisSkala lama) =>
      lama.suhu != suhu ||
      lama.setPoint != setPoint ||
      lama.warnaIsi != warnaIsi ||
      lama.warnaLewat != warnaLewat ||
      lama.warnaJalur != warnaJalur;
}
