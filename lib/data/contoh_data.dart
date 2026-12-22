import '../models/aturan_otomasi.dart';
import '../models/log_kejadian.dart';
import '../models/perangkat.dart';

/// Data contoh agar aplikasi langsung bisa dicoba.
///
/// Kegunaan: pada Tahap 1 data hanya ada di memori. Pada Tahap 2 data ini
/// dimasukkan ke SQLite satu kali saat database pertama kali dibuat.
/// Tiga ruangan masing-masing berisi satu sensor suhu dan satu pendingin.

List<Perangkat> contohPerangkat(DateTime sekarang) => [
      Perangkat(
        id: 'p1',
        nama: 'Sensor Suhu Lab Komputer 1',
        lokasi: 'Lab Komputer 1',
        jenis: JenisPerangkat.sensorSuhu,
        nilaiTerakhir: 27.4,
        diperbarui: sekarang,
      ),
      Perangkat(
        id: 'p2',
        nama: 'AC Lab Komputer 1',
        lokasi: 'Lab Komputer 1',
        jenis: JenisPerangkat.pendingin,
        nilaiTerakhir: 24,
        aktif: false,
        diperbarui: sekarang,
      ),
      Perangkat(
        id: 'p3',
        nama: 'Sensor Suhu Lab Jaringan',
        lokasi: 'Lab Jaringan',
        jenis: JenisPerangkat.sensorSuhu,
        nilaiTerakhir: 28.6,
        diperbarui: sekarang,
      ),
      Perangkat(
        id: 'p4',
        nama: 'AC Lab Jaringan',
        lokasi: 'Lab Jaringan',
        jenis: JenisPerangkat.pendingin,
        nilaiTerakhir: 23,
        diperbarui: sekarang,
      ),
      Perangkat(
        id: 'p5',
        nama: 'Sensor Suhu Ruang Server',
        lokasi: 'Ruang Server',
        jenis: JenisPerangkat.sensorSuhu,
        nilaiTerakhir: 22.8,
        diperbarui: sekarang,
      ),
      Perangkat(
        id: 'p6',
        nama: 'AC Ruang Server',
        lokasi: 'Ruang Server',
        jenis: JenisPerangkat.pendingin,
        nilaiTerakhir: 20,
        diperbarui: sekarang,
      ),
    ];

List<AturanOtomasi> contohAturan() => const [
      AturanOtomasi(id: 'a1', lokasi: 'Lab Komputer 1', setPoint: 28),
      AturanOtomasi(id: 'a2', lokasi: 'Lab Jaringan', setPoint: 27),
      AturanOtomasi(id: 'a3', lokasi: 'Ruang Server', setPoint: 24),
    ];

List<LogKejadian> contohLog(DateTime sekarang) => [
      LogKejadian(
        id: 'l1',
        waktu: sekarang.subtract(const Duration(minutes: 12)),
        lokasi: 'Lab Jaringan',
        jenis: JenisLog.suhuTinggi,
        suhu: 27.3,
        setPoint: 27,
        pesan: 'Suhu Lab Jaringan 27,3 °C melampaui set point 27,0 °C',
      ),
      LogKejadian(
        id: 'l2',
        waktu: sekarang.subtract(const Duration(minutes: 12)),
        lokasi: 'Lab Jaringan',
        jenis: JenisLog.pendinginNyala,
        suhu: 27.3,
        setPoint: 27,
        pesan: 'Pendingin Lab Jaringan dinyalakan otomatis pada 27,3 °C',
      ),
    ];
