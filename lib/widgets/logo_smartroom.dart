import 'package:flutter/material.dart';

/// Logo SmartRoom (rumah dan termometer) untuk latar PanelUtama.
///
/// Kegunaan: halaman Login dan Drawer memakai gambar yang sama dengan
/// ikon aplikasi dan splash screen. Panel berwarna hitam di mode terang,
/// jadi logonya memakai versi krem, dan sebaliknya di mode gelap.
class LogoSmartRoom extends StatelessWidget {
  const LogoSmartRoom({super.key, required this.ukuran});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final terang = Theme.of(context).brightness == Brightness.light;
    // Gambar sumber punya ruang kosong di tepinya; Align dan ClipRect
    // memotongnya agar logo sejajar dengan teks di bawahnya.
    const bagianTerisi = 0.72;
    return ClipRect(
      child: Align(
        widthFactor: bagianTerisi,
        heightFactor: bagianTerisi,
        child: Image.asset(
          terang
              ? 'assets/icon/splash_dark.png'
              : 'assets/icon/splash.png',
          width: ukuran / bagianTerisi,
          height: ukuran / bagianTerisi,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
