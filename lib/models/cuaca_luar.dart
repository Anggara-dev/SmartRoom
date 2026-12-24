import 'dart:math';

import 'package:flutter/foundation.dart';

import '../utils/format.dart';

/// Suhu luar pada satu jam tertentu (bagian `hourly` dari Open-Meteo).
class SuhuPerJam {
  const SuhuPerJam(this.waktu, this.suhu);

  final DateTime waktu;
  final double suhu;

  @override
  bool operator ==(Object other) =>
      other is SuhuPerJam && other.waktu == waktu && other.suhu == suhu;

  @override
  int get hashCode => Object.hash(waktu, suhu);
}

/// Cuaca di luar gedung dari Open-Meteo.
///
/// Kegunaan: pembanding suhu ruangan. Bila suhu luar jauh lebih panas,
/// wajar pendingin bekerja lebih keras dan suhu ruangan lebih cepat naik.
class CuacaLuar {
  const CuacaLuar({
    required this.waktu,
    required this.suhu,
    required this.kelembapan,
    this.perJam = const [],
  });

  /// Waktu pengukuran menurut zona waktu lokasi (WITA untuk Parepare).
  final DateTime waktu;

  /// Suhu udara 2 meter di atas tanah (°C).
  final double suhu;

  /// Kelembapan relatif (%).
  final double kelembapan;

  /// Prakiraan suhu per jam untuk hari ini; boleh kosong.
  final List<SuhuPerJam> perJam;

  /// Membaca respons `GET /v1/forecast` Open-Meteo, contohnya:
  ///
  /// ```json
  /// {"current": {"time": "2026-12-24T14:15", "temperature_2m": 29.4,
  ///              "relative_humidity_2m": 82},
  ///  "hourly": {"time": ["2026-12-24T00:00", ...],
  ///             "temperature_2m": [26.3, ...]}}
  /// ```
  ///
  /// Melempar [FormatException] bila bagian `current` tidak ada.
  factory CuacaLuar.fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) {
      throw const FormatException('Bagian "current" tidak ada.');
    }
    // Data per jam bersifat tambahan: bila tidak ada, daftar dibiarkan
    // kosong dan halaman menampilkan keadaan kosong.
    final hourly = json['hourly'];
    final jam = hourly is Map ? (hourly['time'] as List? ?? []) : [];
    final suhuJam =
        hourly is Map ? (hourly['temperature_2m'] as List? ?? []) : [];

    return CuacaLuar(
      waktu: DateTime.parse(current['time'] as String),
      suhu: (current['temperature_2m'] as num).toDouble(),
      kelembapan: (current['relative_humidity_2m'] as num).toDouble(),
      perJam: [
        for (var i = 0; i < min(jam.length, suhuJam.length); i++)
          if (suhuJam[i] != null)
            SuhuPerJam(DateTime.parse(jam[i] as String),
                (suhuJam[i] as num).toDouble()),
      ],
    );
  }

  /// Bentuknya sama dengan respons Open-Meteo, sehingga cache di SQLite
  /// dapat dibaca kembali dengan [CuacaLuar.fromJson].
  Map<String, dynamic> toJson() => {
        'current': {
          'time': _iso(waktu),
          'temperature_2m': suhu,
          'relative_humidity_2m': kelembapan,
        },
        'hourly': {
          'time': [for (final j in perJam) _iso(j.waktu)],
          'temperature_2m': [for (final j in perJam) j.suhu],
        },
      };

  /// Format waktu Open-Meteo, misalnya 2026-12-24T14:15.
  static String _iso(DateTime d) => '${d.year}-${duaDigit(d.month)}-'
      '${duaDigit(d.day)}T${formatJamMenit(d)}';

  @override
  bool operator ==(Object other) =>
      other is CuacaLuar &&
      other.waktu == waktu &&
      other.suhu == suhu &&
      other.kelembapan == kelembapan &&
      listEquals(other.perJam, perJam);

  @override
  int get hashCode =>
      Object.hash(waktu, suhu, kelembapan, Object.hashAll(perJam));
}
