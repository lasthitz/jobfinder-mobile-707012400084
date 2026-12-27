import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobfinder_mobile_707012400084/cubits/connectivity_cubit.dart';
import 'package:jobfinder_mobile_707012400084/cubits/theme_cubit.dart';
import 'package:jobfinder_mobile_707012400084/app.dart';
import 'package:jobfinder_mobile_707012400084/models/lowongan.dart';
import 'package:jobfinder_mobile_707012400084/models/lamaran.dart';
import 'package:jobfinder_mobile_707012400084/models/upload_file.dart';
import 'package:jobfinder_mobile_707012400084/models/user.dart';
import 'package:jobfinder_mobile_707012400084/pages/home_page.dart';
import 'package:jobfinder_mobile_707012400084/services/api_service.dart';
import 'package:jobfinder_mobile_707012400084/services/local_db.dart';

class FakeLocalDb extends Fake implements LocalDb {
  String? token;
  User? user;
  List<Lowongan> jobs = [];
  List<Lamaran> applications = [];

  @override
  Future<User?> getSessionUser() async => user;
  @override
  Future<void> updateSessionUser(User value) async => user = value;
  @override
  Future<List<Lowongan>> getLowongan() async => jobs;
  @override
  Future<List<Lamaran>> getLamaran() async => applications;
  @override
  Future<void> replaceLowongan(List<Lowongan> rows, {String? syncedAt}) async {
    jobs = rows;
    if (syncedAt != null) settings['last_sync_lowongan'] = syncedAt;
  }

  @override
  Future<void> replaceLamaran(
    List<Lamaran> rows, {
    int? sessionUserId,
    String? syncedAt,
  }) async {
    if (sessionUserId != null && user?.id != sessionUserId) return;
    applications = rows;
    if (syncedAt != null) settings['last_sync_lamaran'] = syncedAt;
  }

  @override
  Future<void> saveLamaran(Lamaran row, {int? sessionUserId}) async {
    applications = [row, ...applications.where((a) => a.id != row.id)];
  }

  @override
  Future<void> saveLowongan(Lowongan row) async {
    jobs = [row, ...jobs.where((a) => a.id != row.id)];
  }

  @override
  Future<void> deleteLowongan(int id) async =>
      jobs = jobs.where((a) => a.id != id).toList();
  @override
  Future<void> deleteLamaran(int id) async =>
      applications = applications.where((a) => a.id != id).toList();
  final settings = <String, String>{};

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> saveSession(String token, User user) async {
    this.token = token;
    this.user = user;
  }

  @override
  Future<void> clearSession() async {
    token = null;
    user = null;
    applications = [];
  }

  @override
  Future<String?> getSetting(String key) async => settings[key];

  @override
  Future<void> saveSetting(String key, String value) async {
    settings[key] = value;
  }
}

const userJson = {
  'id': 7,
  'name': 'Pengguna Uji',
  'email': 'uji@example.test',
  'role': 'pelamar',
};
const lowonganJson = {
  'id': 12,
  'posisi': 'Developer',
  'perusahaan': 'Perusahaan Uji',
  'lokasi_kerja': 'Bandung',
};
const lamaranJson = {
  'id': 20,
  'user_id': 7,
  'lowongan_id': 12,
  'deskripsi_lamaran': 'Deskripsi uji',
};

http.Response jsonResponse(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test(
    'Simulasi kontrak endpoint, token, pembungkus data dan multipart',
    () async {
      final db = FakeLocalDb();
      final calls = <String>[];
      final client = MockClient((request) async {
        final path = request.url.path;
        calls.add('${request.method} $path');
        expect(request.headers['Accept'], 'application/json');

        if (path == '/api/register') {
          expect(request.method, 'POST');
          expect(request.headers.containsKey('Authorization'), false);
          expect(
            jsonDecode(request.body)['password_confirmation'],
            'password-uji',
          );
          return jsonResponse({
            'token': 'token-register',
            'user': userJson,
          }, 201);
        }
        if (path == '/api/login') {
          expect(request.method, 'POST');
          expect(jsonDecode(request.body)['email'], 'uji@example.test');
          return jsonResponse({'token': 'token-uji', 'user': userJson});
        }
        if (path == '/api/me' ||
            path == '/api/logout' ||
            path.startsWith('/api/lamaran') ||
            (path.startsWith('/api/lowongan') && request.method != 'GET')) {
          expect(request.headers['Authorization'], 'Bearer token-uji');
        }
        if (path == '/api/me') return jsonResponse({'data': userJson});
        if (path == '/api/logout') {
          expect(request.method, 'POST');
          return jsonResponse({'message': 'Logout berhasil'});
        }
        if (path.startsWith('/api/lowongan')) {
          if (request.method == 'DELETE') {
            return http.Response('', 204);
          }
          if (request.method == 'GET' && path == '/api/lowongan') {
            return jsonResponse({
              'data': [lowonganJson],
            });
          }
          if (request.method == 'POST' || request.method == 'PATCH') {
            expect(jsonDecode(request.body)['lokasi_kerja'], 'Bandung');
            expect(jsonDecode(request.body)['gaji'], 7500000);
          }
          return jsonResponse({
            'data': lowonganJson,
          }, request.method == 'POST' ? 201 : 200);
        }
        if (path.startsWith('/api/lamaran')) {
          if (request.method == 'GET') {
            return jsonResponse({
              'data': [lamaranJson],
            });
          }
          if (request.method == 'DELETE') {
            return jsonResponse({'message': 'Dihapus'});
          }
          expect(request.method, 'POST');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data;'),
          );
          expect(request.body, contains('name="cv"; filename="uji.pdf"'));
          expect(request.body, contains('name="lowongan_id"'));
          expect(request.body, contains('name="deskripsi_lamaran"'));
          if (path == '/api/lamaran/20') {
            expect(request.body, contains('name="_method"'));
            expect(request.body, contains('PATCH'));
          }
          return jsonResponse({
            'data': lamaranJson,
          }, path == '/api/lamaran' ? 201 : 200);
        }
        fail('Endpoint tidak dikenal: ${request.method} $path');
      });
      addTearDown(client.close);
      final api = ApiService(client: client, db: db);

      await api.register(
        'Pengguna Uji',
        'uji@example.test',
        'password-uji',
        'password-uji',
      );
      expect(db.token, isNull);
      expect(
        (await api.login('uji@example.test', 'password-uji')).role,
        'pelamar',
      );
      expect(db.token, 'token-uji');
      expect((await api.getMe()).id, 7);
      expect((await api.getLowongan()).single.id, 12);
      expect((await api.getLowonganDetail(12)).id, 12);
      await api.createLowongan(
        'Developer',
        'Perusahaan Uji',
        'Bandung',
        gaji: 7500000,
      );
      await api.updateLowongan(
        12,
        'Developer',
        'Perusahaan Uji',
        'Bandung',
        gaji: 7500000,
      );
      await api.deleteLowongan(12);
      expect((await api.getLamaran()).single.id, 20);
      final cv = UploadFile(
        name: 'uji.pdf',
        bytes: Uint8List.fromList([37, 80, 68, 70]),
      );
      await api.createLamaran(12, 'Deskripsi uji', cv: cv);
      await api.updateLamaran(20, 12, 'Deskripsi baru', cv: cv);
      await api.deleteLamaran(20);
      await api.logout();
      expect(db.token, isNull);
      expect(db.user, isNull);
      expect(calls.length, 13);
    },
  );

  for (final status in [401, 403, 404, 409, 422]) {
    test('Simulasi respons $status menghasilkan pesan error', () async {
      final api = ApiService(
        db: FakeLocalDb(),
        client: MockClient((request) async => jsonResponse({}, status)),
      );
      await expectLater(
        api.getLowongan(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', status)
              .having((e) => e.message.isNotEmpty, 'ada pesan', true),
        ),
      );
    });
  }

  test('Error validasi 422 menampilkan pesan field dari server', () async {
    final api = ApiService(
      db: FakeLocalDb(),
      client: MockClient(
        (request) async => jsonResponse({
          'message': 'Validasi gagal',
          'errors': {
            'email': ['Email tidak valid'],
            'password': ['Password terlalu pendek'],
          },
        }, 422),
      ),
    );
    await expectLater(
      api.getLowongan(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'pesan validasi',
          'Email tidak valid\nPassword terlalu pendek',
        ),
      ),
    );
  });

  test('Logout tetap membersihkan sesi lokal saat server gagal', () async {
    final db = FakeLocalDb()..token = 'token-uji';
    final api = ApiService(
      db: db,
      client: MockClient(
        (request) async => jsonResponse({'message': 'Gagal'}, 500),
      ),
    );
    await expectLater(api.logout(), throwsA(isA<ApiException>()));
    expect(db.token, isNull);
  });

  testWidgets('Request dibatasi timeout 10 detik dengan jam simulasi', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final api = ApiService(
      db: FakeLocalDb(),
      client: MockClient((request) => pending.future),
    );
    final result = expectLater(
      api.getLowongan(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'kode koneksi', 0)
            .having((e) => e.message, 'pesan', 'Gagal terhubung ke server'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    await result;
    pending.complete(jsonResponse({'data': []}));
    await tester.pump();
  });

  testWidgets('Sesi kosong membuka login tanpa menghubungi server', (
    tester,
  ) async {
    var calls = 0;
    final api = ApiService(
      db: FakeLocalDb(),
      client: MockClient((req) async {
        calls++;
        return jsonResponse({}, 500);
      }),
    );
    await tester.pumpWidget(MyApp(api: api, chooseCv: () async => null));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Masuk ke JobFinder'), findsOneWidget);
  });

  testWidgets(
    'Sesi lokal dan cache tetap tersedia saat server mati, Coba Lagi menyinkronkan data',
    (tester) async {
      final db = FakeLocalDb()
        ..user = User.fromJson(userJson)
        ..token = 'token-uji'
        ..jobs = [Lowongan.fromJson(lowonganJson)];
      var available = false;
      final api = ApiService(
        db: db,
        client: MockClient((req) async {
          if (!available) throw http.ClientException('Offline');
          if (req.url.path.endsWith('/me')) {
            return jsonResponse({'data': userJson});
          }
          return jsonResponse({'data': []});
        }),
      );
      await tester.pumpWidget(MyApp(api: api, chooseCv: () async => null));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(
        find.text('Mode Offline – menampilkan data tersimpan'),
        findsOneWidget,
      );
      await tester.tap(find.text('Lowongan'));
      await tester.pumpAndSettle();
      expect(find.text('Developer'), findsOneWidget);
      available = true;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Developer'), findsNothing);
      expect(find.text('Online'), findsOneWidget);
      expect(db.jobs, isEmpty);
    },
  );
  test(
    'ThemeCubit memakai pengaturan lokal dan status 403 bukan offline',
    () async {
      final db = FakeLocalDb();
      db.settings['theme_mode'] = 'dark';
      final theme = ThemeCubit(db, await ThemeCubit.loadSavedTheme(db));
      expect(theme.state, ThemeMode.dark);
      await theme.toggleTheme();
      expect(db.settings['theme_mode'], 'light');
      final connection = ConnectivityCubit();
      connection.updateFromStatus(0);
      expect(connection.state, false);
      connection.updateFromStatus(403);
      expect(connection.state, true);
      await theme.close();
      await connection.close();
    },
  );
  testWidgets(
    'Token kedaluwarsa saat form terbuka menghapus sesi dan menutup halaman pribadi',
    (tester) async {
      final db = FakeLocalDb()
        ..user = User.fromJson({...userJson, 'role': 'admin'})
        ..token = 'uji';
      final api = ApiService(
        db: db,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/me')) {
            return jsonResponse({'data': db.user!.toJson()});
          }
          if (request.method == 'POST') {
            return jsonResponse({'message': 'Unauthenticated.'}, 401);
          }
          return jsonResponse({'data': []});
        }),
      );
      await tester.pumpWidget(MyApp(api: api, chooseCv: () async => null));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lowongan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah lowongan'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.enterText(find.byType(TextFormField).at(i), 'Uji');
      }
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(db.token, isNull);
      expect(find.text('Masuk ke JobFinder'), findsOneWidget);
      expect(find.text('Simpan'), findsNothing);
    },
  );
}
