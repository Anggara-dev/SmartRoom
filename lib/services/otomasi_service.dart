import '../models/aturan_otomasi.dart';
import '../models/log_kejadian.dart';
import '../utils/format.dart';

/// Hasil penilaian satu ruangan pada satu langkah simulasi.
class HasilEvaluasi {
  const HasilEvaluasi({this.kejadian = const [], this.pendingin});

  /// Kejadian yang perlu dicatat ke log, urut sesuai terjadinya.
  final List<JenisLog> kejadian;

  /// Perintah untuk pendingin: true = nyalakan, false = matikan,
  /// null = biarkan seperti sekarang.
  final bool? pendingin;
}

/// Logika otomasi pendingin berdasarkan set point.
///
/// Kegunaan: memisahkan aturan "kapan pendingin menyala" dari state dan
/// tampilan. Fungsinya murni (hanya bergantung pada parameter), sehingga
/// mudah diuji dengan unit test tanpa timer atau tampilan.
class OtomasiService {
  OtomasiService._();

  /// Menilai perubahan suhu ruangan dari [suhuSebelum] ke [suhuSekarang].
  ///
  /// Aturan:
  /// 1. Suhu naik melewati set point: catat "suhu tinggi".
  /// 2. Suhu turun kembali ke set point atau di bawahnya: catat
  ///    "suhu normal".
  /// 3. Bila aturan aktif dan suhu di atas set point sementara pendingin
  ///    mati: nyalakan pendingin.
  /// 4. Bila aturan aktif dan suhu sudah turun sampai batas mati
  ///    (set point dikurangi histeresis) sementara pendingin menyala:
  ///    matikan pendingin.
  ///
  /// Kejadian suhu hanya dicatat saat melewati batas, bukan di setiap
  /// langkah, agar log tidak penuh oleh catatan yang sama.
  static HasilEvaluasi evaluasi({
    required double suhuSebelum,
    required double suhuSekarang,
    required AturanOtomasi aturan,
    required bool pendinginMenyala,
  }) {
    final kejadian = <JenisLog>[];
    bool? pendingin;

    if (suhuSebelum <= aturan.setPoint && suhuSekarang > aturan.setPoint) {
      kejadian.add(JenisLog.suhuTinggi);
    } else if (suhuSebelum > aturan.setPoint &&
        suhuSekarang <= aturan.setPoint) {
      kejadian.add(JenisLog.suhuNormal);
    }

    if (aturan.aktif) {
      if (suhuSekarang > aturan.setPoint && !pendinginMenyala) {
        pendingin = true;
        kejadian.add(JenisLog.pendinginNyala);
      } else if (suhuSekarang <= aturan.batasMati && pendinginMenyala) {
        pendingin = false;
        kejadian.add(JenisLog.pendinginMati);
      }
    }

    return HasilEvaluasi(kejadian: kejadian, pendingin: pendingin);
  }

  /// Kalimat log untuk setiap jenis kejadian.
  static String pesan(
    JenisLog jenis, {
    required String lokasi,
    required double suhu,
    required double setPoint,
  }) {
    final s = formatSuhu(suhu);
    final sp = formatSuhu(setPoint);
    return switch (jenis) {
      JenisLog.suhuTinggi => 'Suhu $lokasi $s melampaui set point $sp',
      JenisLog.suhuNormal => 'Suhu $lokasi kembali normal ($s)',
      JenisLog.pendinginNyala =>
        'Pendingin $lokasi dinyalakan otomatis pada $s',
      JenisLog.pendinginMati => 'Pendingin $lokasi dimatikan pada $s',
    };
  }
}
