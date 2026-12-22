import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/services/otomasi_service.dart';

/// Kegunaan: menguji inti fitur Soal D, yaitu kapan pendingin menyala,
/// kapan mati, dan kejadian apa yang dicatat.
void main() {
  // Set point 28 °C dengan histeresis 1 °C: menyala di atas 28, mati
  // pada 27 atau lebih rendah.
  const aturan = AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 28);

  group('OtomasiService.evaluasi', () {
    test('suhu melewati set point: catat suhu tinggi dan nyalakan AC', () {
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: 27.8,
        suhuSekarang: 28.3,
        aturan: aturan,
        pendinginMenyala: false,
      );
      expect(hasil.kejadian, [JenisLog.suhuTinggi, JenisLog.pendinginNyala]);
      expect(hasil.pendingin, isTrue);
    });

    test('otomasi mati: suhu tinggi tetap dicatat, AC tidak disentuh', () {
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: 27.8,
        suhuSekarang: 28.3,
        aturan: aturan.copyWith(aktif: false),
        pendinginMenyala: false,
      );
      expect(hasil.kejadian, [JenisLog.suhuTinggi]);
      expect(hasil.pendingin, isNull);
    });

    test('tetap di atas set point tidak mencatat ulang suhu tinggi', () {
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: 28.5,
        suhuSekarang: 28.9,
        aturan: aturan,
        pendinginMenyala: true,
      );
      expect(hasil.kejadian, isEmpty);
      expect(hasil.pendingin, isNull);
    });

    test('histeresis: di antara batas mati dan set point AC tetap menyala',
        () {
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: 28.2,
        suhuSekarang: 27.6,
        aturan: aturan,
        pendinginMenyala: true,
      );
      // Suhu sudah normal, tetapi AC belum dimatikan karena belum 27 °C.
      expect(hasil.kejadian, [JenisLog.suhuNormal]);
      expect(hasil.pendingin, isNull);
    });

    test('suhu turun sampai batas mati: AC dimatikan', () {
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: 27.3,
        suhuSekarang: 26.9,
        aturan: aturan,
        pendinginMenyala: true,
      );
      expect(hasil.kejadian, [JenisLog.pendinginMati]);
      expect(hasil.pendingin, isFalse);
    });
  });
}
