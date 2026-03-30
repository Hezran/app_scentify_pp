class Parfum {
  final int id;
  final String merk;
  final String nama;
  final String konsentrasi;
  final String ukuran;
  final int harga;
  final String aroma;
  final String gender;
  final String rangeUmur;
  final String imageUrl;

  Parfum({
    required this.id,
    required this.merk,
    required this.nama,
    required this.konsentrasi,
    required this.ukuran,
    required this.harga,
    required this.aroma,
    required this.gender,
    required this.rangeUmur,
    required this.imageUrl,
  });

  factory Parfum.fromJson(Map<String, dynamic> json) {
    return Parfum(
      id: json['id_parfum'],
      merk: json['merk_parfum'],
      nama: json['nama_parfum'],
      konsentrasi: json['konsentrasi'],
      ukuran: json['ukuran'],
      harga: json['harga'],
      aroma: json['aroma'],
      gender: json['gender'],
      rangeUmur: json['range_umur'],
      imageUrl: json['image_url'] ?? '', // Bisa kosong
    );
  }
}
