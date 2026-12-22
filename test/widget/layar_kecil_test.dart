import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/main.dart';

/// Kegunaan: syarat Praktikum 6 "tanpa overflow pada ukuran layar
/// berbeda". Semua halaman dibuka pada layar HP kecil (360 x 640).
/// Bila ada widget yang meluber, Flutter melaporkan error dan test gagal.
void main() {
  testWidgets('semua halaman tidak overflow di layar 360x640',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3; // 1080/3 x 1920/3 = 360 x 640
    // Ukuran layar dikembalikan setelah test selesai.
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartRoomApp(sekarang: DateTime(2026, 12, 23)));
    await tester.pumpAndSettle();

    // Empat tab utama.
    for (final tab in ['Perangkat', 'Otomasi', 'Log', 'Dasbor']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }

    // Form tambah perangkat (tab Perangkat lalu tombol +).
    await tester.tap(find.text('Perangkat').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fab_tambah_perangkat')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Perangkat'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Halaman Pengaturan dari Drawer.
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_pengaturan')));
    await tester.pumpAndSettle();
    expect(find.text('Interval simulasi sensor'), findsOneWidget);
  });
}
