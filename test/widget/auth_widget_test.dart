import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/main.dart';
import 'package:smart_room/services/sinkron_service.dart';
import 'package:smart_room/state/log_state.dart';
import 'package:smart_room/state/otomasi_state.dart';
import 'package:smart_room/state/perangkat_state.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:smart_room/storage/preferensi_storage.dart';

import '../helpers/auth_palsu.dart';
import '../helpers/penyimpanan_uji.dart';

/// Kegunaan: memastikan alur login, daftar, keluar, dan halaman Data Cloud
/// (Tahap 4) berjalan seperti yang dilihat pengguna, tanpa Firebase asli.
void main() {
  final sekarang = DateTime(2026, 12, 24, 9);
  const email = 'petugas@ith.ac.id';
  const sandi = 'uji123456';

  Future<AuthServicePalsu> bukaAplikasi(WidgetTester tester) async {
    final auth = AuthServicePalsu(akun: {email: sandi});
    await tester.pumpWidget(SmartRoomApp(sekarang: sekarang, authService: auth));
    await tester.pumpAndSettle();
    return auth;
  }

  Future<void> isiLogin(WidgetTester tester, String e, String s) async {
    await tester.enterText(find.byKey(const Key('input_email')), e);
    await tester.enterText(find.byKey(const Key('input_sandi')), s);
    await tester.tap(find.byKey(const Key('tombol_masuk')));
    await tester.pumpAndSettle();
  }

  testWidgets('belum masuk: AuthGate menampilkan halaman Login',
      (tester) async {
    await bukaAplikasi(tester);

    expect(find.byKey(const Key('tombol_masuk')), findsOneWidget);
    expect(find.byKey(const Key('ruangan_Lab Jaringan')), findsNothing);
  });

  testWidgets('form login memvalidasi email dan kata sandi', (tester) async {
    await bukaAplikasi(tester);

    await isiLogin(tester, 'bukan-email', '123');

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);
  });

  testWidgets('kata sandi salah menampilkan pesan error', (tester) async {
    await bukaAplikasi(tester);

    await isiLogin(tester, email, 'salah999');

    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(find.byKey(const Key('tombol_masuk')), findsOneWidget);
  });

  testWidgets('login berhasil membuka dasbor, keluar kembali ke Login',
      (tester) async {
    await bukaAplikasi(tester);

    await isiLogin(tester, email, sandi);
    expect(find.byKey(const Key('ruangan_Lab Jaringan')), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text(email), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu_keluar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi_keluar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('tombol_masuk')), findsOneWidget);
  });

  testWidgets('daftar akun baru langsung masuk ke dasbor', (tester) async {
    await bukaAplikasi(tester);

    await tester.tap(find.byKey(const Key('ke_daftar')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('daftar_email')), 'baru@ith.ac.id');
    await tester.enterText(find.byKey(const Key('daftar_sandi')), sandi);
    await tester.enterText(find.byKey(const Key('daftar_ulangi')), 'beda1234');
    await tester.tap(find.byKey(const Key('tombol_daftar')));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi tidak sama'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('daftar_ulangi')), sandi);
    await tester.tap(find.byKey(const Key('tombol_daftar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ruangan_Lab Jaringan')), findsOneWidget);
    expect(find.text('Daftar Akun'), findsNothing);
  });

  group('Data Cloud', () {
    late AppDatabase database;
    late FakeFirebaseFirestore cloud;
    late SinkronService sinkron;
    late PerangkatState perangkat;
    late OtomasiState otomasi;
    late LogState log;

    /// Membuat database, state, dan SinkronService yang belum dimulai.
    Future<void> siapkanLayanan(WidgetTester tester) async {
      await tester.runAsync(() async {
        pakaiPreferensiUji();
        database = await bukaDatabaseUji(isiContoh: true, jam: () => sekarang);
        cloud = FakeFirebaseFirestore();
        perangkat = await PerangkatState.muat(database.perangkat);
        otomasi = await OtomasiState.muat(database.aturan);
        log = await LogState.muat(database.log);
        sinkron = SinkronService(
          firestore: cloud,
          database: database,
          preferensi: PreferensiStorage(),
          perangkat: perangkat,
          otomasi: otomasi,
          log: log,
          interval: null,
          jam: () => sekarang,
        );
      });
    }

    Future<void> pasangAplikasi(WidgetTester tester, AuthServicePalsu auth) async {
      await tester.pumpWidget(SmartRoomApp(
        sekarang: sekarang,
        perangkat: perangkat,
        otomasi: otomasi,
        log: log,
        authService: auth,
        sinkronService: sinkron,
      ));
      await tester.pumpAndSettle();
    }

    Future<void> siapkan(WidgetTester tester) async {
      await siapkanLayanan(tester);
      final pengguna = AuthServicePalsu.penggunaUntuk(email);
      await tester.runAsync(() => sinkron.mulai(pengguna));
      await pasangAplikasi(tester, AuthServicePalsu(masukSebagai: pengguna));
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu_cloud')));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }

    tearDown(() async {
      sinkron.berhenti();
      await database.tutup();
    });

    // SinkronService memanggil notifyListeners() begitu dimulai. Bila
    // dimulai saat halaman masih dibangun, Flutter melempar "setState() or
    // markNeedsBuild() called during build" dan test ini gagal.
    testWidgets('login memulai sinkronisasi tanpa error saat build',
        (tester) async {
      await siapkanLayanan(tester);
      await pasangAplikasi(tester, AuthServicePalsu(akun: {email: sandi}));
      expect(sinkron.pengguna, isNull);

      await isiLogin(tester, email, sandi);
      expect(tester.takeException(), isNull);
      expect(sinkron.pengguna?.email, email);

      // Menunggu SQLite asli selesai supaya sinkron pertama tuntas.
      for (var i = 0; i < 100 && sinkron.terakhirBerhasil == null; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump();
      }
      expect(sinkron.terakhirBerhasil, sekarang);
    });

    testWidgets('menampilkan log dari Firestore dan status sinkron',
        (tester) async {
      await siapkan(tester);

      expect(find.text('Data Cloud'), findsOneWidget);
      expect(find.byKey(const Key('cloud_l1')), findsOneWidget);
      expect(find.byKey(const Key('cloud_l2')), findsOneWidget);
      expect(find.textContaining('Semua perubahan tersimpan di cloud'),
          findsOneWidget);
    });

    testWidgets('dokumen yang dihapus di cloud langsung hilang (realtime)',
        (tester) async {
      await siapkan(tester);

      await tester.runAsync(() async {
        await cloud
            .collection('users')
            .doc(AuthServicePalsu.penggunaUntuk(email).uid)
            .collection('log')
            .doc('l2')
            .delete();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cloud_l2')), findsNothing);
      expect(find.byKey(const Key('cloud_l1')), findsOneWidget);
    });
  });
}
