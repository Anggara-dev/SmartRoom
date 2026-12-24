/// Fungsi bantu untuk menampilkan angka dan waktu dalam format Indonesia.
library;

const List<String> _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Suhu satu angka desimal dengan koma, misalnya 27,5 °C.
String formatSuhu(double celsius) =>
    '${celsius.toStringAsFixed(1).replaceAll('.', ',')} °C';

/// Angka dua digit, misalnya 7 menjadi 07.
String duaDigit(int n) => n.toString().padLeft(2, '0');

/// Jam dengan detik, misalnya 08:05:09.
String formatJam(DateTime d) =>
    '${duaDigit(d.hour)}:${duaDigit(d.minute)}:${duaDigit(d.second)}';

/// Jam tanpa detik, misalnya 14:00 (prakiraan suhu per jam).
String formatJamMenit(DateTime d) => '${duaDigit(d.hour)}:${duaDigit(d.minute)}';

/// Tanggal singkat, misalnya 23 Des 2026.
String formatTanggal(DateTime d) =>
    '${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// Gabungan tanggal dan jam untuk daftar log.
String formatTanggalJam(DateTime d) => '${formatTanggal(d)}, ${formatJam(d)}';
