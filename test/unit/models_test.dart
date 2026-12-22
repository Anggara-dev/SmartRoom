import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/models/aturan_otomasi.dart';
import 'package:smart_room/models/log_kejadian.dart';
import 'package:smart_room/models/perangkat.dart';

/// Kegunaan: memastikan model dapat diubah ke Map dan kembali tanpa ada
/// nilai yang berubah. Ini penting untuk SQLite (Tahap 2) dan Firestore
/// (Tahap 4).
void main() {
  group('Model', () {
    test('Perangkat toMap lalu fromMap menghasilkan object yang sama', () {
      final p = Perangkat(
        id: 'p1',
        nama: 'Sensor Lab',
        lokasi: 'Lab Komputer 1',
        jenis: JenisPerangkat.sensorSuhu,
        nilaiTerakhir: 27.5,
        aktif: false,
        diperbarui: DateTime(2026, 12, 23, 9, 30),
      );
      final map = p.toMap();

      // bool disimpan 0/1 dan enum disimpan sebagai nama.
      expect(map['aktif'], 0);
      expect(map['jenis'], 'sensorSuhu');
      expect(Perangkat.fromMap(map), p);
      expect(p.labelStatus, 'Offline');
    });

    test('AturanOtomasi menghitung batas mati dari histeresis', () {
      const a = AturanOtomasi(id: 'a1', lokasi: 'Lab', setPoint: 28);
      expect(a.batasMati, 27);
      // Nilai bulat dari database (int) tetap terbaca sebagai double.
      final dariDb = AturanOtomasi.fromMap(
          {'id': 'a1', 'lokasi': 'Lab', 'set_point': 28, 'aktif': 1,
           'histeresis': 1});
      expect(dariDb, a);
    });

    test('LogKejadian toMap lalu fromMap menghasilkan object yang sama', () {
      final log = LogKejadian(
        id: 'l1',
        waktu: DateTime(2026, 12, 23, 10),
        lokasi: 'Lab Jaringan',
        jenis: JenisLog.suhuTinggi,
        suhu: 28.1,
        setPoint: 27,
        pesan: 'Suhu tinggi',
      );
      expect(LogKejadian.fromMap(log.toMap()), log);
    });
  });
}
