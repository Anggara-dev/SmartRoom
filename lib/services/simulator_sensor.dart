import 'dart:math';

import '../models/perangkat.dart';

/// Sumber pembacaan suhu untuk sensor.
///
/// Kegunaan: MonitorState hanya mengenal kontrak ini, bukan kelas
/// tertentu. Di aplikasi dipakai [SimulatorSensor], sedangkan di test
/// dipakai sumber palsu yang nilainya sudah ditentukan.
abstract class SumberSuhu {
  /// Mengembalikan suhu terbaru (°C) untuk [sensor].
  double bacaSuhu(Perangkat sensor, {required bool pendinginMenyala});
}

/// Simulasi sensor suhu, karena soal membolehkan data sensor
/// disimulasikan oleh aplikasi.
///
/// Cara kerja: bila pendingin di ruangan mati, suhu naik perlahan
/// (panas dari orang dan komputer); bila menyala, suhu turun. Ditambah
/// sedikit gangguan acak agar terlihat seperti sensor sungguhan.
class SimulatorSensor implements SumberSuhu {
  /// [acak] dapat diisi Random(seed) agar hasilnya bisa diulang.
  SimulatorSensor({Random? acak}) : _acak = acak ?? Random();

  final Random _acak;

  /// Batas suhu yang masuk akal untuk ruangan.
  static const double suhuMin = 18;
  static const double suhuMaks = 36;

  @override
  double bacaSuhu(Perangkat sensor, {required bool pendinginMenyala}) {
    final perubahan = pendinginMenyala
        ? -(0.2 + _acak.nextDouble() * 0.5) // turun 0,2 sampai 0,7 °C
        : 0.1 + _acak.nextDouble() * 0.4; // naik 0,1 sampai 0,5 °C
    final gangguan = (_acak.nextDouble() - 0.5) * 0.2; // ±0,1 °C
    final hasil = (sensor.nilaiTerakhir + perubahan + gangguan)
        .clamp(suhuMin, suhuMaks);
    // Dibulatkan satu angka desimal seperti tampilan sensor.
    return (hasil * 10).roundToDouble() / 10;
  }
}
