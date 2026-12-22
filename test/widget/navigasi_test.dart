import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/main.dart';

/// Kegunaan: memastikan navigasi utama dan passing data antar halaman
/// berjalan seperti yang dilihat pengguna.
void main() {
  // Waktu tetap agar data contoh selalu sama di setiap test.
  final sekarang = DateTime(2026, 12, 23, 9);

  testWidgets('BottomNavigationBar berpindah antar tab', (tester) async {
    await tester.pumpWidget(SmartRoomApp(sekarang: sekarang));
    await tester.pumpAndSettle();

    // Tab Dasbor menampilkan kartu setiap ruangan.
    expect(find.byKey(const Key('ruangan_Lab Jaringan')), findsOneWidget);

    await tester.tap(find.text('Perangkat').last);
    await tester.pumpAndSettle();
    expect(find.text('AC Lab Komputer 1'), findsOneWidget);

    await tester.tap(find.text('Otomasi').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('switch_otomasi_a1')), findsOneWidget);

    await tester.tap(find.text('Log').last);
    await tester.pumpAndSettle();
    expect(find.text('Log Kejadian'), findsOneWidget);
  });

  testWidgets('detail perangkat menerima object dari daftar', (tester) async {
    await tester.pumpWidget(SmartRoomApp(sekarang: sekarang));
    await tester.tap(find.text('Perangkat').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sensor Suhu Ruang Server'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Perangkat'), findsOneWidget);
    expect(find.text('22,8 °C'), findsOneWidget);
    expect(find.text('Ruang Server'), findsOneWidget);
  });

  testWidgets('switch otomasi mematikan aturan ruangan', (tester) async {
    await tester.pumpWidget(SmartRoomApp(sekarang: sekarang));
    await tester.tap(find.text('Otomasi').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('switch_otomasi_a1')));
    await tester.pumpAndSettle();

    final saklar =
        tester.widget<Switch>(find.byKey(const Key('switch_otomasi_a1')));
    expect(saklar.value, isFalse);
    expect(find.textContaining('Otomasi mati'), findsOneWidget);
  });
}
