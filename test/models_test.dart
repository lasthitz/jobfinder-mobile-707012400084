import 'package:flutter_test/flutter_test.dart';
import 'package:jobfinder_mobile_707012400084/models/lamaran.dart';
import 'package:jobfinder_mobile_707012400084/models/lowongan.dart';
import 'package:jobfinder_mobile_707012400084/models/user.dart';

void main() {
  test('Sesi menyimpan id pengguna dan role dengan benar', () {
    final user = User.fromJson({
      'id': '7',
      'name': 'Pelamar Uji',
      'email': 'uji@example.test',
      'role': 'pelamar',
    });

    final row = user.toMap();
    expect(row['user_id'], 7);
    expect(row.containsKey('id'), false);
    expect(User.fromMap(row).toJson(), user.toJson());
  });

  test('Gaji nullable dan angka dari JSON bisa disimpan sebagai integer', () {
    final lowongan = Lowongan.fromJson({
      'id': '12',
      'posisi': 'Developer',
      'perusahaan': 'Perusahaan Uji',
      'lokasi_kerja': 'Bandung',
      'deskripsi': null,
      'gaji': '7500000',
      'created_at': '2026-12-10T08:00:00Z',
    });

    expect(lowongan.gaji, 7500000);
    expect(lowongan.deskripsi, isNull);
    expect(Lowongan.fromMap(lowongan.toMap()).toJson(), lowongan.toJson());

    final tanpaGaji = Lowongan.fromJson({...lowongan.toJson(), 'gaji': null});
    expect(Lowongan.fromMap(tanpaGaji.toMap()).gaji, isNull);
  });

  test('Relasi ringkas lamaran memakai id dari foreign key', () {
    final lamaran = Lamaran.fromJson({
      'id': '20',
      'user_id': '7',
      'lowongan_id': '12',
      'deskripsi_lamaran': 'Saya tertarik pada posisi ini.',
      'nama_cv': 'CV Uji.pdf',
      'cv_url': 'http://example.test/cv/20',
      'lowongan': {'posisi': 'Developer', 'perusahaan': 'Perusahaan Uji'},
      'user': {'name': 'Pelamar Uji'},
      'created_at': '2026-12-10T09:00:00Z',
    });

    expect(lamaran.lowongan!.id, 12);
    expect(lamaran.user!.id, 7);

    final row = lamaran.toMap();
    expect(row.values.every((v) => v == null || v is String || v is int), true);
    final cached = Lamaran.fromMap(row);
    expect(cached.lowongan!.posisi, 'Developer');
    expect(cached.lowongan!.perusahaan, 'Perusahaan Uji');
    expect(cached.user!.name, 'Pelamar Uji');
    expect(cached.namaCv, 'CV Uji.pdf');
    expect(cached.cvUrl, lamaran.cvUrl);
    expect(cached.createdAt, lamaran.createdAt);
  });

  test('Lamaran tanpa CV dan tanpa relasi tetap bisa dibaca dari cache', () {
    final lamaran = Lamaran.fromJson({
      'id': 21,
      'user_id': 7,
      'lowongan_id': 12,
      'deskripsi_lamaran': 'Lamaran tanpa CV.',
      'created_at': '2026-12-10T09:30:00Z',
    });

    final cached = Lamaran.fromMap(lamaran.toMap());
    expect(cached.namaCv, isNull);
    expect(cached.cvUrl, isNull);
    expect(cached.lowongan, isNull);
    expect(cached.user, isNull);
    expect(cached.toJson(), lamaran.toJson());
  });
}
