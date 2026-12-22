/// Jenis kejadian yang dicatat di log.
enum JenisLog {
  /// Suhu ruangan naik melewati set point.
  suhuTinggi('Suhu tinggi'),

  /// Suhu ruangan turun kembali ke set point atau di bawahnya.
  suhuNormal('Suhu normal'),

  /// Pendingin dinyalakan otomatis oleh aturan.
  pendinginNyala('Pendingin menyala'),

  /// Pendingin dimatikan otomatis oleh aturan.
  pendinginMati('Pendingin mati');

  const JenisLog(this.label);

  /// Teks pada chip filter halaman Log.
  final String label;
}

/// Satu catatan kejadian di sebuah ruangan.
///
/// Kegunaan: riwayat yang dapat dibaca petugas lab, misalnya kapan suhu
/// melampaui set point dan kapan pendingin menyala. Pada Tahap 4 log ini
/// juga dikirim ke Firestore dan memicu notifikasi FCM.
class LogKejadian {
  const LogKejadian({
    required this.id,
    required this.waktu,
    required this.lokasi,
    required this.jenis,
    required this.suhu,
    required this.setPoint,
    required this.pesan,
  });

  final String id;
  final DateTime waktu;
  final String lokasi;
  final JenisLog jenis;

  /// Suhu ruangan saat kejadian terjadi.
  final double suhu;

  /// Set point yang berlaku saat itu, untuk pembanding.
  final double setPoint;

  /// Kalimat yang ditampilkan di daftar log.
  final String pesan;

  Map<String, Object?> toMap() => {
        'id': id,
        'waktu': waktu.millisecondsSinceEpoch,
        'lokasi': lokasi,
        'jenis': jenis.name,
        'suhu': suhu,
        'set_point': setPoint,
        'pesan': pesan,
      };

  factory LogKejadian.fromMap(Map<String, Object?> map) => LogKejadian(
        id: map['id'] as String,
        waktu: DateTime.fromMillisecondsSinceEpoch(map['waktu'] as int),
        lokasi: map['lokasi'] as String,
        jenis: JenisLog.values.byName(map['jenis'] as String),
        suhu: (map['suhu'] as num).toDouble(),
        setPoint: (map['set_point'] as num).toDouble(),
        pesan: map['pesan'] as String,
      );

  @override
  bool operator ==(Object other) =>
      other is LogKejadian &&
      other.id == id &&
      other.waktu == waktu &&
      other.lokasi == lokasi &&
      other.jenis == jenis &&
      other.suhu == suhu &&
      other.setPoint == setPoint &&
      other.pesan == pesan;

  @override
  int get hashCode =>
      Object.hash(id, waktu, lokasi, jenis, suhu, setPoint, pesan);
}
