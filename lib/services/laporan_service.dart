import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/log_kejadian.dart';
import 'api_exception.dart';

/// POST laporan kejadian suhu tinggi ke server.
///
/// Kegunaan: petugas lab dapat meneruskan kejadian suhu tinggi ke server
/// pengelola gedung. Karena belum ada server kampus, dipakai server
/// simulasi JSONPlaceholder: data diterima dan dibalas `201 Created`
/// beserta `id`, tetapi tidak benar-benar disimpan.
class LaporanService {
  LaporanService({
    http.Client? client,
    this.baseUrl = 'https://jsonplaceholder.typicode.com',
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  /// Mengirim [log] sebagai JSON lalu mengembalikan id laporan dari server.
  Future<int> kirim(LogKejadian log) async {
    final response = await kirimDenganBatasWaktu(
      () => _client.post(
        Uri.parse('$baseUrl/posts'),
        headers: headerJson,
        body: jsonEncode(log.toJson()),
      ),
      timeout,
    );

    if (response.statusCode != 201) {
      throw ApiException.server(response.statusCode, 'mengirim laporan');
    }
    final data = bacaJson(response.body);
    final id = data is Map<String, dynamic> ? data['id'] : null;
    if (id is! int) throw const ApiException.format();
    return id;
  }
}
