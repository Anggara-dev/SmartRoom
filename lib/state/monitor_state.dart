import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/log_kejadian.dart';
import '../services/otomasi_service.dart';
import '../services/simulator_sensor.dart';
import '../utils/id_generator.dart';
import 'log_state.dart';
import 'otomasi_state.dart';
import 'perangkat_state.dart';

/// Penggerak monitoring: membaca sensor secara berkala lalu menjalankan
/// aturan otomasi.
///
/// Kegunaan: membuat dasbor terasa realtime. Setiap [langkah]:
/// 1. membaca suhu baru semua sensor online dari [SumberSuhu];
/// 2. memperbarui PerangkatState;
/// 3. menilai setiap ruangan dengan OtomasiService;
/// 4. menyalakan/mematikan pendingin dan mencatat kejadian ke LogState.
///
/// MonitorState sendiri hanya menyimpan status simulasi (berjalan atau
/// tidak), sedangkan data perangkat, aturan, dan log tetap di state
/// masing-masing.
class MonitorState extends ChangeNotifier {
  /// Parameter bernama `this._x` (Dart 3.13) tetap dipanggil dengan nama
  /// tanpa garis bawah, misalnya `MonitorState(perangkat: ...)`.
  MonitorState({
    required this._perangkat,
    required this._otomasi,
    required this._log,
    required this._sumber,
    this._interval = const Duration(seconds: 3),
    DateTime Function()? jam,
  }) : _jam = jam ?? DateTime.now;

  final PerangkatState _perangkat;
  final OtomasiState _otomasi;
  final LogState _log;
  final SumberSuhu _sumber;

  /// Sumber waktu "sekarang"; dapat diganti saat pengujian.
  final DateTime Function() _jam;

  Duration _interval;
  Timer? _timer;
  DateTime? _terakhir;
  int _jumlahLangkah = 0;

  /// True selama timer simulasi berjalan.
  bool get berjalan => _timer != null;

  Duration get interval => _interval;

  /// Waktu pembacaan sensor terakhir (null bila belum pernah).
  DateTime? get terakhir => _terakhir;

  int get jumlahLangkah => _jumlahLangkah;

  /// Menjalankan simulasi: satu [langkah] setiap [interval].
  void mulai() {
    if (berjalan) return;
    _timer = Timer.periodic(_interval, (_) => langkah());
    notifyListeners();
  }

  void hentikan() {
    if (!berjalan) return;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  /// Dipakai tombol play/pause di AppBar.
  void toggle() => berjalan ? hentikan() : mulai();

  /// Mengganti interval; timer dibuat ulang bila sedang berjalan.
  void aturInterval(Duration interval) {
    if (_interval == interval) return;
    _interval = interval;
    if (berjalan) {
      _timer?.cancel();
      _timer = Timer.periodic(_interval, (_) => langkah());
    }
    notifyListeners();
  }

  /// Satu putaran monitoring untuk semua ruangan.
  ///
  /// Dipisah dari timer agar dapat dipanggil langsung oleh unit test.
  ///
  /// Method state (perbaruiNilai, setPendingin, tambah) mengubah memori
  /// seketika lalu mengembalikan Future penulisan ke SQLite. Future itu
  /// dikumpulkan di [penulisan] dan baru ditunggu di akhir, sehingga
  /// logika otomasi tidak tertahan oleh proses simpan.
  Future<void> langkah() async {
    final penulisan = <Future<void>>[];
    final sekarang = _jam();
    final daftarLokasi = _perangkat.daftarLokasi;

    // 1. Simpan suhu sebelum diperbarui untuk mendeteksi saat suhu
    //    melewati set point.
    final suhuSebelum = {
      for (final lokasi in daftarLokasi) lokasi: _perangkat.suhuRuangan(lokasi),
    };

    // 2. Baca suhu baru setiap sensor online.
    final bacaan = <String, double>{};
    for (final lokasi in daftarLokasi) {
      final menyala = _perangkat.pendinginMenyala(lokasi);
      for (final sensor in _perangkat.sensorDi(lokasi)) {
        if (!sensor.aktif) continue;
        bacaan[sensor.id] =
            _sumber.bacaSuhu(sensor, pendinginMenyala: menyala);
      }
    }
    penulisan.add(_perangkat.perbaruiNilai(bacaan, sekarang));

    // 3. Nilai setiap ruangan yang punya aturan dan sensor online.
    for (final lokasi in daftarLokasi) {
      final aturan = _otomasi.aturanUntuk(lokasi);
      final sebelum = suhuSebelum[lokasi];
      final sesudah = _perangkat.suhuRuangan(lokasi);
      if (aturan == null || sebelum == null || sesudah == null) continue;

      // Ruangan tanpa pendingin tetap dicatat suhunya, tetapi tidak ada
      // pendingin yang bisa dikendalikan.
      final adaPendingin = _perangkat.pendinginDi(lokasi).isNotEmpty;
      final hasil = OtomasiService.evaluasi(
        suhuSebelum: sebelum,
        suhuSekarang: sesudah,
        aturan: adaPendingin ? aturan : aturan.copyWith(aktif: false),
        pendinginMenyala: _perangkat.pendinginMenyala(lokasi),
      );

      // 4. Jalankan perintah pendingin lalu catat kejadiannya.
      final perintah = hasil.pendingin;
      if (perintah != null) {
        penulisan.add(_perangkat.setPendingin(lokasi, perintah, sekarang));
      }
      for (final jenis in hasil.kejadian) {
        penulisan.add(_log.tambah(LogKejadian(
          id: buatId(),
          waktu: sekarang,
          lokasi: lokasi,
          jenis: jenis,
          suhu: sesudah,
          setPoint: aturan.setPoint,
          pesan: OtomasiService.pesan(
            jenis,
            lokasi: lokasi,
            suhu: sesudah,
            setPoint: aturan.setPoint,
          ),
        )));
      }
    }

    _terakhir = sekarang;
    _jumlahLangkah++;
    notifyListeners();

    // Menunggu semua penulisan SQLite langkah ini selesai.
    await Future.wait(penulisan);
  }

  /// Timer wajib dihentikan saat state dibuang agar tidak terus berjalan
  /// di latar belakang.
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
