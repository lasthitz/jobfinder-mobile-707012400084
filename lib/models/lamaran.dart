import 'lowongan.dart';
import 'user.dart';

class Lamaran {
  final int id;
  final int userId;
  final int lowonganId;
  final String deskripsiLamaran;
  final String? namaCv;
  final String? cvUrl;
  final Lowongan? lowongan;
  final User? user;
  final String createdAt;

  Lamaran({
    required this.id,
    required this.userId,
    required this.lowonganId,
    required this.deskripsiLamaran,
    this.namaCv,
    this.cvUrl,
    this.lowongan,
    this.user,
    this.createdAt = '',
  });

  factory Lamaran.fromJson(Map<String, dynamic> json) {
    return Lamaran(
      id: int.parse(json['id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      lowonganId: int.parse(json['lowongan_id'].toString()),
      deskripsiLamaran: json['deskripsi_lamaran'] ?? '',
      namaCv: json['nama_cv'],
      cvUrl: json['cv_url'],

      lowongan: json['lowongan'] == null
          ? null
          : Lowongan.fromJson({'id': json['lowongan_id'], ...json['lowongan']}),
      user: json['user'] == null
          ? null
          : User.fromJson({'id': json['user_id'], ...json['user']}),
      createdAt: json['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'lowongan_id': lowonganId,
      'deskripsi_lamaran': deskripsiLamaran,
      'nama_cv': namaCv,
      'cv_url': cvUrl,
      'lowongan': lowongan?.toJson(),
      'user': user?.toJson(),
      'created_at': createdAt,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'lowongan_id': lowonganId,
      'deskripsi_lamaran': deskripsiLamaran,
      'nama_cv': namaCv,
      'cv_url': cvUrl,
      'lowongan_posisi': lowongan?.posisi,
      'lowongan_perusahaan': lowongan?.perusahaan,
      'user_name': user?.name,
      'created_at': createdAt,
    };
  }

  factory Lamaran.fromMap(Map<String, dynamic> map) {
    return Lamaran(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      lowonganId: map['lowongan_id'] as int,
      deskripsiLamaran: map['deskripsi_lamaran'] as String,
      namaCv: map['nama_cv'] as String?,
      cvUrl: map['cv_url'] as String?,
      lowongan: map['lowongan_posisi'] == null
          ? null
          : Lowongan(
              id: map['lowongan_id'] as int,
              posisi: map['lowongan_posisi'] as String,
              perusahaan: map['lowongan_perusahaan'] as String? ?? '',
              lokasiKerja: '',
            ),
      user: map['user_name'] == null
          ? null
          : User(
              id: map['user_id'] as int,
              name: map['user_name'] as String,
              email: '',
              role: '',
            ),
      createdAt: map['created_at'] as String,
    );
  }
}
