import 'package:http/http.dart' as http;

import '../models/cuaca_luar.dart';
import '../storage/cache_cuaca_dao.dart';
import 'api_exception.dart';

/// Hasil memuat suhu luar.
class HasilCuaca {
  const HasilCuaca({
    required this.cuaca,
    required this.diambil,
    this.dariCache = false,
    this.galat,
  });

  final CuacaLuar cuaca;

  /// Waktu data berhasil diambil dari server.
  final DateTime diambil;

  /// True bila server gagal dihubungi sehingga data diambil dari cache
  /// SQLite (mode offline).
  final bool dariCache;

  /// Penyebab server gagal, bila [dariCache] bernilai true.
  final ApiException? galat;
}

/// GET suhu luar Parepare dari Open-Meteo (gratis, tanpa API key).
///
/// Kegunaan: pembanding suhu ruangan pada halaman Suhu Luar. Pola
/// offline-first: setiap hasil GET disimpan ke tabel `cache_cuaca`; bila
/// server gagal (offline, timeout, error), data terakhir tetap tampil.
///
/// [client] dapat diganti `MockClient` saat pengujian sehingga test tidak
/// membutuhkan internet.
class CuacaService {
  CuacaService({
    http.Client? client,
    this._cache,
    this.baseUrl = 'https://api.open-meteo.com',
    this.timeout = const Duration(seconds: 10),
    DateTime Function()? jam,
  })  : _client = client ?? http.Client(),
        _jam = jam ?? DateTime.now;

  final http.Client _client;

  /// Cache SQLite; null berarti tanpa cache (hanya dari server).
  final CacheCuacaDao? _cache;
  final String baseUrl;
  final Duration timeout;
  final DateTime Function() _jam;

  /// Koordinat Parepare, lokasi kampus ITH.
  static const double lintang = -4.01;
  static const double bujur = 119.62;

  /// URL lengkap request GET, misalnya:
  /// `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62`
  /// `&current=temperature_2m,relative_humidity_2m&hourly=temperature_2m`
  /// `&forecast_days=1&timezone=auto`
  Uri get uri => Uri.parse('$baseUrl/v1/forecast').replace(queryParameters: {
        'latitude': '$lintang',
        'longitude': '$bujur',
        'current': 'temperature_2m,relative_humidity_2m',
        'hourly': 'temperature_2m',
        'forecast_days': '1',
        'timezone': 'auto',
      });

  /// GET langsung ke server tanpa cache.
  Future<CuacaLuar> ambilDariServer() async {
    final response = await kirimDenganBatasWaktu(
        () => _client.get(uri, headers: headerJson), timeout);

    if (response.statusCode != 200) {
      throw ApiException.server(response.statusCode, 'mengambil suhu luar');
    }
    final data = bacaJson(response.body);
    if (data is! Map<String, dynamic>) throw const ApiException.format();
    try {
      return CuacaLuar.fromJson(data);
    } on FormatException {
      throw const ApiException.format();
    } on TypeError {
      // Misalnya "temperature_2m" berisi teks, bukan angka.
      throw const ApiException.format();
    }
  }

  /// Memuat suhu luar secara offline-first.
  ///
  /// Melempar [ApiException] hanya bila server gagal dan cache masih
  /// kosong (aplikasi belum pernah berhasil mengambil data).
  Future<HasilCuaca> muat() async {
    try {
      final cuaca = await ambilDariServer();
      final diambil = _jam();
      await _cache?.simpan(cuaca, diambil);
      return HasilCuaca(cuaca: cuaca, diambil: diambil);
    } on ApiException catch (e) {
      final cache = await _cache?.baca();
      if (cache == null) rethrow;
      return HasilCuaca(
        cuaca: cache.cuaca,
        diambil: cache.diambil,
        dariCache: true,
        galat: e,
      );
    }
  }
}
