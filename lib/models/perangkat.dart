/// Jenis perangkat yang dipasang di ruangan.
enum JenisPerangkat {
  /// Sensor yang membaca suhu ruangan dalam derajat Celsius.
  sensorSuhu('Sensor suhu'),

  /// Pendingin ruangan (AC) yang dapat dinyalakan otomatis.
  pendingin('Pendingin (AC)');

  const JenisPerangkat(this.label);

  /// Teks yang ditampilkan di layar.
  final String label;
}

/// Perangkat di sebuah ruangan: sensor suhu atau pendingin.
///
/// Kegunaan: model utama aplikasi. Dipakai oleh dasbor, daftar perangkat,
/// halaman detail (dikirim sebagai object), dan simulator sensor.
/// Object bersifat immutable; perubahan dibuat lewat [copyWith].
class Perangkat {
  const Perangkat({
    required this.id,
    required this.nama,
    required this.lokasi,
    required this.jenis,
    required this.nilaiTerakhir,
    required this.diperbarui,
    this.aktif = true,
  });

  /// Id unik berupa teks, juga dipakai sebagai id dokumen Firestore.
  final String id;
  final String nama;

  /// Nama ruangan, misalnya "Lab Komputer 1". Perangkat dikelompokkan
  /// per lokasi, dan setiap lokasi punya satu aturan otomasi.
  final String lokasi;
  final JenisPerangkat jenis;

  /// Sensor: suhu terakhir yang terbaca. Pendingin: suhu setelan AC.
  final double nilaiTerakhir;

  /// Sensor: online atau offline. Pendingin: menyala atau mati.
  final bool aktif;

  /// Waktu nilai atau status terakhir berubah.
  final DateTime diperbarui;

  bool get isSensor => jenis == JenisPerangkat.sensorSuhu;

  /// Label status sesuai jenis perangkat.
  String get labelStatus {
    if (isSensor) return aktif ? 'Online' : 'Offline';
    return aktif ? 'Menyala' : 'Mati';
  }

  /// Membuat salinan dengan sebagian nilai diganti.
  Perangkat copyWith({
    String? nama,
    String? lokasi,
    JenisPerangkat? jenis,
    double? nilaiTerakhir,
    bool? aktif,
    DateTime? diperbarui,
  }) {
    return Perangkat(
      id: id,
      nama: nama ?? this.nama,
      lokasi: lokasi ?? this.lokasi,
      jenis: jenis ?? this.jenis,
      nilaiTerakhir: nilaiTerakhir ?? this.nilaiTerakhir,
      aktif: aktif ?? this.aktif,
      diperbarui: diperbarui ?? this.diperbarui,
    );
  }

  /// Mengubah object menjadi Map untuk SQLite (Tahap 2).
  ///
  /// SQLite tidak punya tipe bool dan tanggal, jadi [aktif] disimpan 0/1
  /// dan [diperbarui] disimpan sebagai milidetik sejak 1970.
  Map<String, Object?> toMap() => {
        'id': id,
        'nama': nama,
        'lokasi': lokasi,
        'jenis': jenis.name,
        'nilai_terakhir': nilaiTerakhir,
        'aktif': aktif ? 1 : 0,
        'diperbarui': diperbarui.millisecondsSinceEpoch,
      };

  /// Kebalikan [toMap]: membaca satu baris tabel menjadi object.
  factory Perangkat.fromMap(Map<String, Object?> map) => Perangkat(
        id: map['id'] as String,
        nama: map['nama'] as String,
        lokasi: map['lokasi'] as String,
        jenis: JenisPerangkat.values.byName(map['jenis'] as String),
        // num agar nilai bulat dari database (misalnya 24) tetap terbaca.
        nilaiTerakhir: (map['nilai_terakhir'] as num).toDouble(),
        aktif: map['aktif'] == 1,
        diperbarui:
            DateTime.fromMillisecondsSinceEpoch(map['diperbarui'] as int),
      );

  /// Dua perangkat sama bila seluruh isinya sama. Dipakai oleh
  /// context.select agar halaman detail hanya dibangun ulang saat
  /// perangkat tersebut benar-benar berubah.
  @override
  bool operator ==(Object other) =>
      other is Perangkat &&
      other.id == id &&
      other.nama == nama &&
      other.lokasi == lokasi &&
      other.jenis == jenis &&
      other.nilaiTerakhir == nilaiTerakhir &&
      other.aktif == aktif &&
      other.diperbarui == diperbarui;

  @override
  int get hashCode => Object.hash(
      id, nama, lokasi, jenis, nilaiTerakhir, aktif, diperbarui);
}
