class Lowongan {
  final int id;
  final String posisi;
  final String perusahaan;
  final String lokasiKerja;
  final String? deskripsi;
  final int? gaji;
  final String createdAt;

  Lowongan({
    required this.id,
    required this.posisi,
    required this.perusahaan,
    required this.lokasiKerja,
    this.deskripsi,
    this.gaji,
    this.createdAt = '',
  });

  factory Lowongan.fromJson(Map<String, dynamic> json) {
    return Lowongan(
      id: int.parse(json['id'].toString()),
      posisi: json['posisi'] ?? '',
      perusahaan: json['perusahaan'] ?? '',
      lokasiKerja: json['lokasi_kerja'] ?? '',
      deskripsi: json['deskripsi'],
      gaji: int.tryParse(json['gaji'].toString()),
      createdAt: json['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'posisi': posisi,
      'perusahaan': perusahaan,
      'lokasi_kerja': lokasiKerja,
      'deskripsi': deskripsi,
      'gaji': gaji,
      'created_at': createdAt,
    };
  }

  Map<String, dynamic> toMap() {
    return toJson();
  }

  factory Lowongan.fromMap(Map<String, dynamic> map) {
    return Lowongan(
      id: map['id'] as int,
      posisi: map['posisi'] as String,
      perusahaan: map['perusahaan'] as String,
      lokasiKerja: map['lokasi_kerja'] as String,
      deskripsi: map['deskripsi'] as String?,
      gaji: map['gaji'] as int?,
      createdAt: map['created_at'] as String,
    );
  }
}
