import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/data/contoh_data.dart';
import 'package:smart_room/main.dart';
import 'package:smart_room/state/perangkat_state.dart';

/// Kegunaan: memastikan kalimat ringkasan di dasbor sesuai dengan suhu
/// dan set point, dan ikut berubah saat sensor diperbarui.
void main() {
  final sekarang = DateTime(2026, 12, 23, 9);

  testWidgets('ringkasan dasbor mengikuti suhu ruangan', (tester) async {
    final perangkat = PerangkatState(awal: contohPerangkat(sekarang));
    await tester.pumpWidget(
        SmartRoomApp(sekarang: sekarang, perangkat: perangkat));
    await tester.pumpAndSettle();

    // Data contoh: hanya Lab Jaringan (28,6 °C) di atas set point 27 °C.
    expect(find.text('1 ruangan terlalu panas'), findsOneWidget);
    expect(find.text('Lab Jaringan 1,6 °C di atas set point'), findsOneWidget);

    await perangkat.perbaruiNilai({'p3': 26.0}, sekarang);
    await tester.pumpAndSettle();
    expect(find.text('Semua ruangan dalam batas'), findsOneWidget);
    expect(find.text('Lab Komputer 1 0,6 °C di bawah set point'),
        findsOneWidget);
  });

  testWidgets('dasbor tanpa perangkat memberi petunjuk', (tester) async {
    await tester.pumpWidget(
        SmartRoomApp(sekarang: sekarang, perangkat: PerangkatState()));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada ruangan yang dipantau'), findsOneWidget);
  });
}
