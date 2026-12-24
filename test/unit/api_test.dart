import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/models/cuaca_luar.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/services/api_exception.dart';
import 'package:smart_room/services/cuaca_service.dart';
import 'package:smart_room/services/laporan_service.dart';

import '../helpers/server_palsu.dart';

/// Kegunaan: memastikan model JSON, request GET/POST, dan penanganan
/// error REST API benar tanpa internet (memakai server palsu).
void main() {
  late ServerPalsu server;

  setUp(() => server = ServerPalsu());

  Matcher galat(JenisGalatApi jenis) =>
      throwsA(isA<ApiException>().having((e) => e.jenis, 'jenis', jenis));

  group('CuacaLuar', () {
    test('fromJson membaca suhu sekarang dan suhu per jam', () {
      final cuaca = CuacaLuar.fromJson(jsonCuacaContoh);

      expect(cuaca.suhu, 29.4);
      expect(cuaca.kelembapan, 82);
      expect(cuaca.waktu, DateTime(2026, 12, 24, 14, 15));
      expect(cuaca.perJam, hasLength(4));
      expect(cuaca.perJam.last, SuhuPerJam(DateTime(2026, 12, 24, 15), 28.7));
    });

    test('toJson dapat dibaca kembali dengan fromJson (untuk cache)', () {
      final cuaca = CuacaLuar.fromJson(jsonCuacaContoh);
      expect(CuacaLuar.fromJson(cuaca.toJson()), cuaca);
    });

    test('tanpa bagian hourly, daftar per jam kosong', () {
      final cuaca = CuacaLuar.fromJson({'current': jsonCuacaContoh['current']});
      expect(cuaca.perJam, isEmpty);
    });
  });

  group('CuacaService GET', () {
    test('meminta koordinat Parepare dan zona waktu lokal', () async {
      final cuaca =
          await CuacaService(client: server.client).ambilDariServer();

      expect(cuaca.suhu, 29.4);
      final url = server.request.single.url;
      expect(url.host, 'api.open-meteo.com');
      expect(url.queryParameters, {
        'latitude': '-4.01',
        'longitude': '119.62',
        'current': 'temperature_2m,relative_humidity_2m',
        'hourly': 'temperature_2m',
        'forecast_days': '1',
        'timezone': 'auto',
      });
    });

    test('HTTP selain 200 menjadi galat server beserta kodenya', () async {
      server.statusCuaca = 503;

      await expectLater(
        CuacaService(client: server.client).ambilDariServer(),
        throwsA(isA<ApiException>()
            .having((e) => e.jenis, 'jenis', JenisGalatApi.server)
            .having((e) => e.statusCode, 'statusCode', 503)),
      );
    });

    test('bukan JSON atau tanpa bagian current menjadi galat format',
        () async {
      final service = CuacaService(client: server.client);

      server.bodyCuaca = '<html>Bad Gateway</html>';
      await expectLater(service.ambilDariServer(), galat(JenisGalatApi.format));

      server.bodyCuaca = jsonEncode({'hourly': {}});
      await expectLater(service.ambilDariServer(), galat(JenisGalatApi.format));
    });

    test('tanpa internet menjadi galat offline', () async {
      server.offline = true;
      await expectLater(CuacaService(client: server.client).ambilDariServer(),
          galat(JenisGalatApi.offline));
    });

    test('server yang terlalu lambat menjadi galat timeout', () async {
      server.tunda = const Duration(milliseconds: 300);
      final service = CuacaService(
          client: server.client, timeout: const Duration(milliseconds: 50));

      await expectLater(service.ambilDariServer(), galat(JenisGalatApi.timeout));
    });
  });

  group('LaporanService POST', () {
    final log = LogKejadian(
      id: 'l9',
      waktu: DateTime(2026, 12, 24, 10, 30),
      lokasi: 'Ruang Server',
      jenis: JenisLog.suhuTinggi,
      suhu: 25.6,
      setPoint: 24,
      pesan: 'Suhu Ruang Server 25,6 °C melampaui set point 24,0 °C',
    );

    test('mengirim JSON dan mengembalikan id dari respons 201', () async {
      final id = await LaporanService(client: server.client).kirim(log);

      expect(id, 101);
      final req = server.laporanMasuk.single;
      expect(req.url.toString(), 'https://jsonplaceholder.typicode.com/posts');
      expect(req.headers['Content-Type'], startsWith('application/json'));
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['idLog'], 'l9');
      expect(body['lokasi'], 'Ruang Server');
      expect(body['jenis'], 'suhuTinggi');
      expect(body['suhu'], 25.6);
    });

    test('status selain 201 menjadi galat server', () async {
      server.statusLaporan = 500;
      await expectLater(LaporanService(client: server.client).kirim(log),
          galat(JenisGalatApi.server));
    });
  });
}
