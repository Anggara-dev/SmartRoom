import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/main.dart';
import 'package:smart_room/models/cuaca_luar.dart';
import 'package:smart_room/services/api_exception.dart';
import 'package:smart_room/services/cuaca_service.dart';
import 'package:smart_room/services/laporan_service.dart';

import '../helpers/server_palsu.dart';

/// CuacaService palsu: setiap muat() menunggu [Completer] yang
/// diselesaikan oleh test, sehingga kondisi loading dapat diperiksa.
class CuacaServicePalsu implements CuacaService {
  final List<Completer<HasilCuaca>> panggilan = [];

  @override
  Future<HasilCuaca> muat() {
    final c = Completer<HasilCuaca>();
    panggilan.add(c);
    return c.future;
  }

  // Bagian lain CuacaService tidak dipakai halaman.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Kegunaan: memastikan halaman Suhu Luar (FutureBuilder) dan tombol
/// "Kirim laporan" menampilkan setiap kondisi REST API dengan benar.
void main() {
  final sekarang = DateTime(2026, 12, 24, 9);
  final cuaca = CuacaLuar.fromJson(jsonCuacaContoh);
  final diambil = DateTime(2026, 12, 24, 8, 45);

  Future<CuacaServicePalsu> bukaSuhuLuar(WidgetTester tester) async {
    final service = CuacaServicePalsu();
    await tester.pumpWidget(
        SmartRoomApp(sekarang: sekarang, cuacaService: service));
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_suhu_luar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return service;
  }

  group('Halaman Suhu Luar', () {
    testWidgets('loading lalu data dan perbandingan dengan ruangan',
        (tester) async {
      final service = await bukaSuhuLuar(tester);
      expect(find.byKey(const Key('memuat_cuaca')), findsOneWidget);

      service.panggilan.single
          .complete(HasilCuaca(cuaca: cuaca, diambil: diambil));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('memuat_cuaca')), findsNothing);
      expect(find.byKey(const Key('suhu_luar')), findsOneWidget);
      expect(find.text('15:00'), findsOneWidget); // data per jam
      // Ruang Server 22,8 °C, suhu luar 29,4 °C: selisih 6,6 °C.
      expect(find.text('6,6 °C lebih dingin dari luar'), findsOneWidget);
      expect(find.byKey(const Key('banner_offline')), findsNothing);
    });

    testWidgets('timeout menampilkan pesan dan tombol Coba lagi',
        (tester) async {
      final service = await bukaSuhuLuar(tester);

      service.panggilan.single.completeError(const ApiException.timeout());
      await tester.pumpAndSettle();
      expect(find.text('Waktu habis'), findsOneWidget);

      await tester.tap(find.byKey(const Key('coba_lagi_cuaca')));
      await tester.pump();
      expect(service.panggilan, hasLength(2));
      service.panggilan.last
          .complete(HasilCuaca(cuaca: cuaca, diambil: diambil));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('suhu_luar')), findsOneWidget);
    });

    testWidgets('mode offline menampilkan cache dengan banner',
        (tester) async {
      final service = await bukaSuhuLuar(tester);

      service.panggilan.single.complete(HasilCuaca(
        cuaca: cuaca,
        diambil: diambil,
        dariCache: true,
        galat: const ApiException.offline(),
      ));
      await tester.pumpAndSettle();

      expect(
          find.text('Mode offline: data tersimpan 24 Des 2026, 08:45:00'),
          findsOneWidget);
      expect(find.byKey(const Key('suhu_luar')), findsOneWidget);
    });

    testWidgets('data per jam kosong menampilkan keadaan kosong',
        (tester) async {
      final service = await bukaSuhuLuar(tester);

      service.panggilan.single.complete(HasilCuaca(
        cuaca: CuacaLuar(waktu: cuaca.waktu, suhu: 28, kelembapan: 80),
        diambil: diambil,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Data per jam tidak tersedia'), findsOneWidget);
    });

    testWidgets('tidak overflow di layar 360x640', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final service = await bukaSuhuLuar(tester);
      service.panggilan.single.complete(HasilCuaca(
          cuaca: cuaca, diambil: diambil, dariCache: true,
          galat: const ApiException.offline()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('banner_offline')), findsOneWidget);
    });
  });

  group('Kirim laporan (POST)', () {
    // Data contoh berisi l1 (suhu tinggi) dan l2 (pendingin menyala).
    Future<ServerPalsu> bukaLog(WidgetTester tester) async {
      final server = ServerPalsu();
      await tester.pumpWidget(SmartRoomApp(
        sekarang: sekarang,
        laporanService: LaporanService(client: server.client),
      ));
      await tester.tap(find.text('Log').last);
      await tester.pumpAndSettle();
      return server;
    }

    testWidgets('hanya log suhu tinggi yang punya tombol laporan',
        (tester) async {
      await bukaLog(tester);

      expect(find.byKey(const Key('kirim_laporan_l1')), findsOneWidget);
      expect(find.byKey(const Key('kirim_laporan_l2')), findsNothing);
    });

    testWidgets('berhasil: server menerima POST dan tanda terkirim muncul',
        (tester) async {
      final server = await bukaLog(tester);

      await tester.tap(find.byKey(const Key('kirim_laporan_l1')));
      await tester.pumpAndSettle();

      expect(server.laporanMasuk, hasLength(1));
      expect(find.text('Laporan terkirim ke server (id 101).'), findsOneWidget);
      expect(find.byKey(const Key('kirim_laporan_l1')), findsNothing);
      expect(find.byKey(const Key('terkirim_l1')), findsOneWidget);
    });

    testWidgets('offline: pesan error dan tombol tetap ada', (tester) async {
      final server = await bukaLog(tester);
      server.offline = true;

      await tester.tap(find.byKey(const Key('kirim_laporan_l1')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Tidak ada koneksi internet.'),
          findsOneWidget);
      expect(find.byKey(const Key('kirim_laporan_l1')), findsOneWidget);
    });
  });
}
