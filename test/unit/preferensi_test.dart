import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/state/settings_state.dart';
import 'package:smart_room/storage/preferensi_storage.dart';

import '../helpers/penyimpanan_uji.dart';

/// Kegunaan: memastikan mode gelap dan interval simulasi tersimpan di
/// shared_preferences dan terbaca lagi saat aplikasi dibuka.
void main() {
  // Setiap test mulai dari preferensi kosong.
  setUp(pakaiPreferensiUji);

  test('nilai bawaan dipakai saat preferensi belum pernah disimpan',
      () async {
    final prefs = PreferensiStorage();
    expect(await prefs.bacaModeGelap(), isFalse);
    expect(await prefs.bacaIntervalSimulasi(), isNull);

    final settings = await SettingsState.muat(prefs);
    expect(settings.themeMode, ThemeMode.light);
    expect(settings.intervalDetik, 3);
  });

  test('perubahan di SettingsState tersimpan dan terbaca lagi', () async {
    final settings = await SettingsState.muat(PreferensiStorage());

    await settings.setModeGelap(true);
    await settings.setIntervalDetik(10);

    // Object baru meniru aplikasi yang dibuka ulang.
    final dibukaLagi = await SettingsState.muat(PreferensiStorage());
    expect(dibukaLagi.modeGelap, isTrue);
    expect(dibukaLagi.themeMode, ThemeMode.dark);
    expect(dibukaLagi.intervalDetik, 10);
  });

  test('interval tersimpan yang tidak valid diganti nilai bawaan', () async {
    final prefs = PreferensiStorage();
    await prefs.simpanIntervalSimulasi(7); // bukan 3, 5, atau 10

    final settings = await SettingsState.muat(prefs);
    expect(settings.intervalDetik, 3);
  });
}
