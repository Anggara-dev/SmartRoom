import 'package:smart_room/models/perangkat.dart';
import 'package:smart_room/services/simulator_sensor.dart';

/// Sumber suhu palsu (fake) untuk test.
///
/// Kegunaan: menggantikan SimulatorSensor yang acak, sehingga test bisa
/// menentukan sendiri suhu berikutnya dan hasilnya selalu sama.
class SumberSuhuPalsu implements SumberSuhu {
  SumberSuhuPalsu([Map<String, double>? nilai]) : nilai = {...?nilai};

  /// Suhu berikutnya per id sensor. Sensor yang tidak ada di sini
  /// mengembalikan nilai terakhirnya (suhu tidak berubah).
  final Map<String, double> nilai;

  /// Mencatat status pendingin yang dikirim MonitorState, untuk diperiksa.
  final List<bool> riwayatPendingin = [];

  @override
  double bacaSuhu(Perangkat sensor, {required bool pendinginMenyala}) {
    riwayatPendingin.add(pendinginMenyala);
    return nilai[sensor.id] ?? sensor.nilaiTerakhir;
  }
}
