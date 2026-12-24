import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Contoh respons asli `GET /v1/forecast` Open-Meteo untuk Parepare,
/// dipersingkat menjadi 4 jam.
const Map<String, dynamic> jsonCuacaContoh = {
  'latitude': -4.042179,
  'longitude': 119.63325,
  'timezone': 'Asia/Makassar',
  'current_units': {'temperature_2m': '°C', 'relative_humidity_2m': '%'},
  'current': {
    'time': '2026-12-24T14:15',
    'interval': 900,
    'temperature_2m': 29.4,
    'relative_humidity_2m': 82,
  },
  'hourly': {
    'time': [
      '2026-12-24T12:00',
      '2026-12-24T13:00',
      '2026-12-24T14:00',
      '2026-12-24T15:00',
    ],
    'temperature_2m': [30.1, 30.0, 29.4, 28.7],
  },
};

/// Server palsu (fake) untuk Open-Meteo dan JSONPlaceholder.
///
/// Kegunaan: dipasang lewat `MockClient`, sehingga test REST API tidak
/// membutuhkan internet dan setiap kondisi (error HTTP, JSON rusak,
/// offline, lambat) dapat diatur lewat field publiknya.
class ServerPalsu {
  /// Status dan isi respons GET cuaca.
  int statusCuaca = 200;
  String bodyCuaca = jsonEncode(jsonCuacaContoh);

  /// Status respons POST laporan.
  int statusLaporan = 201;

  /// Melempar ClientException seperti saat HP tidak terhubung internet.
  bool offline = false;

  /// Menunda setiap respons, untuk menguji timeout.
  Duration? tunda;

  /// Semua request yang diterima, untuk diperiksa oleh test.
  final List<http.Request> request = [];

  List<http.Request> get laporanMasuk =>
      request.where((r) => r.method == 'POST').toList();

  http.Client get client => MockClient((req) async {
        request.add(req);
        if (tunda != null) await Future<void>.delayed(tunda!);
        if (offline) {
          throw http.ClientException('Failed host lookup', req.url);
        }
        if (req.method == 'GET' && req.url.path == '/v1/forecast') {
          return _json(bodyCuaca, statusCuaca);
        }
        if (req.method == 'POST' && req.url.path == '/posts') {
          // JSONPlaceholder mengembalikan data yang dikirim ditambah id.
          final data = jsonDecode(req.body) as Map<String, dynamic>;
          return _json(jsonEncode({...data, 'id': 101}), statusLaporan);
        }
        return _json('{}', 404);
      });

  static http.Response _json(String body, int status) => http.Response(
        body,
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}
