import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobfinder_mobile_707012400084/app.dart';
import 'package:jobfinder_mobile_707012400084/models/upload_file.dart';
import 'package:jobfinder_mobile_707012400084/models/user.dart';
import 'package:jobfinder_mobile_707012400084/services/api_service.dart';

import 'api_service_test.dart'
    show FakeLocalDb, jsonResponse, lowonganJson, lamaranJson, userJson;

const captureDir = String.fromEnvironment('CAPTURE_DIR');
const fontDir = String.fromEnvironment('FONT_DIR');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (fontDir.isEmpty) return;
    final font = FontLoader('Roboto')
      ..addFont(
        File('$fontDir/roboto-regular.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        File('$fontDir/materialicons-regular.otf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await icons.load();
  });

  for (final admin in [false, true]) {
    testWidgets(
      admin
          ? 'Admin mengelola lowongan, melihat dan menghapus lamaran'
          : 'Pelamar mendaftar, login, mengirim dan mengubah CV, lalu logout',
      (tester) async {
        tester.view.physicalSize = const Size(420, 860);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final db = FakeLocalDb();
        final account = {...userJson, 'role': admin ? 'admin' : 'pelamar'};
        final jobs = [Map<String, dynamic>.of(lowonganJson)];
        final applications = <Map<String, dynamic>>[
          if (admin)
            {
              ...lamaranJson,
              'user': {'name': 'Pengguna Uji'},
              'lowongan': lowonganJson,
            },
        ];
        int loginStatus = 401, registerStatus = 409;
        bool rejectEdit = true, serverDown = false;
        final network = StreamController<bool>.broadcast();
        addTearDown(network.close);
        var selected = UploadFile(name: 'foto.png', bytes: Uint8List(5));
        final client = MockClient((request) async {
          if (serverDown) throw http.ClientException('Server offline');
          final path = request.url.path.substring(4);
          switch (path) {
            case '/login':
              return jsonResponse({
                'token': 'token-uji',
                'user': account,
              }, loginStatus);
            case '/register':
              return jsonResponse({}, registerStatus);
            case '/logout':
              return jsonResponse({});
            case '/me':
              return jsonResponse({'data': account});
            case '/lowongan':
              if (request.method == 'GET') return jsonResponse({'data': jobs});
              final row = {
                'id': 15,
                ...jsonDecode(request.body) as Map<String, dynamic>,
              };
              jobs.add(row);
              return jsonResponse({'data': row}, 201);
            case '/lowongan/15':
              if (request.method == 'DELETE') {
                jobs.removeLast();
                return jsonResponse({});
              }
              if (request.method == 'PATCH') {
                jobs.last.addAll(jsonDecode(request.body));
              }
              return jsonResponse({'data': jobs.last});
            case '/lamaran':
              if (request.method == 'GET') {
                return jsonResponse({'data': applications});
              }
              expect(request.body, contains('cv.pdf'));
              final row = {
                ...lamaranJson,
                'nama_cv': 'cv.pdf',
                'lowongan': lowonganJson,
              };
              applications.add(row);
              return jsonResponse({'data': row}, 201);
            case '/lamaran/20':
              if (request.method == 'DELETE') {
                applications.clear();
                return jsonResponse({});
              }
              if (rejectEdit) {
                return jsonResponse({
                  'message': 'Anda tidak berhak mengubah lamaran ini',
                }, 403);
              }
              applications.first['deskripsi_lamaran'] = 'Deskripsi baru';
              return jsonResponse({'data': applications.first});
          }
          throw StateError('Request di luar skenario ${request.method} $path');
        });
        final api = ApiService(db: db, client: client);
        Widget app() => RepaintBoundary(
          key: key,
          child: MyApp(
            api: api,
            network: network.stream,
            chooseCv: () async => selected,
          ),
        );
        Future<void> tap(String label) async {
          final target = find.text(label).last;
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        Future<void> capture(String name) async {
          if (captureDir.isEmpty) return;
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.5);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final dir = Directory(captureDir);
            await dir.create(recursive: true);
            await File('${dir.path}/$name.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        Future<void> field(int index, String value) async {
          await tester.enterText(find.byType(TextFormField).at(index), value);
        }

        if (admin) await db.saveSession('token-uji', User.fromJson(account));
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        if (!admin) {
          await tap('Daftar akun pelamar');
          await field(0, 'Pengguna Uji');
          await field(1, 'uji@example.test');
          await field(2, 'password123');
          await field(3, 'password123');
          await tap('Daftar');
          expect(find.text('Email sudah terdaftar'), findsOneWidget);
          await capture('01-registrasi-409');
          registerStatus = 422;
          await tap('Daftar');
          expect(find.textContaining('Data tidak valid'), findsOneWidget);
          await capture('02-registrasi-422');
          registerStatus = 201;
          await tap('Daftar');
          await field(0, 'uji@example.test');
          await field(1, 'password123');
          await tap('Masuk');
          expect(find.textContaining('Login gagal'), findsOneWidget);
          await capture('03-login-401');
          loginStatus = 200;
          await tap('Masuk');
          expect(db.user?.role, 'pelamar');
        }
        expect(find.text('Dashboard'), findsWidgets);
        await capture(admin ? '04-dashboard-admin' : '05-dashboard-pelamar');
        if (admin) {
          await tap('Lowongan');
          await tap('Tambah lowongan');
          await tap('Simpan');
          expect(find.text('Wajib diisi'), findsNWidgets(3));
          await field(0, 'Analis');
          await field(1, 'Kantor Uji');
          await field(2, 'Bandung');
          await field(3, '4500000');
          await tap('Simpan');
          expect(find.text('Analis'), findsOneWidget);
          await capture('06-tambah-lowongan');
          await tap('Analis');
          expect(find.text('Rp 4.500.000'), findsOneWidget);
          await capture('07-detail-lowongan');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tap('Ubah');
          await field(0, 'Analis Data');
          await tap('Simpan');
          expect(find.text('Analis Data'), findsOneWidget);
          await capture('08-ubah-lowongan');
          await tap('Hapus');
          await capture('09-konfirmasi-hapus');
          await tap('Hapus');
          expect(find.text('Analis Data'), findsNothing);
          await tap('Lamaran');
          expect(find.text('Ubah'), findsNothing);
          expect(find.text('Tambah lamaran'), findsNothing);
          await tap('Hapus');
          await tap('Hapus');
          expect(applications, isEmpty);
        } else {
          await tap('Lowongan');
          expect(find.text('Tambah lowongan'), findsNothing);
          await tester.enterText(find.byType(TextField), 'xyz');
          await tester.pump();
          expect(find.text('Lowongan tidak ditemukan'), findsOneWidget);
          await tap('Lamaran');
          await tap('Tambah lamaran');
          await tap('Pilih CV');
          expect(find.textContaining('Format CV harus'), findsOneWidget);
          await capture('10-format-cv');
          selected = UploadFile(name: 'besar.docx', bytes: Uint8List(2097153));
          await tap('Pilih CV');
          expect(find.text('Ukuran CV maksimal 2 MB'), findsOneWidget);
          await capture('11-ukuran-cv');
          selected = UploadFile(
            name: 'cv.pdf',
            bytes: Uint8List.fromList([37, 80, 68, 70]),
          );
          await tap('Pilih CV');
          await tester.tap(find.byType(DropdownButtonFormField<int>));
          await tester.pumpAndSettle();
          await tap('Developer · Perusahaan Uji');
          await field(0, 'Deskripsi uji');
          await tap('Kirim');
          expect(find.text('Lamaran berhasil dikirim'), findsOneWidget);
          await capture('12-upload-cv');
          await tap('Ubah');
          await field(0, 'Deskripsi baru');
          await tap('Simpan');
          expect(
            find.text('Anda tidak berhak mengubah lamaran ini'),
            findsOneWidget,
          );
          await capture('13-lamaran-403');
          rejectEdit = false;
          await tap('Simpan');
          expect(applications.first['deskripsi_lamaran'], 'Deskripsi baru');

          serverDown = true;
          network.add(false);
          await tester.pumpAndSettle();
          await tap('Tambah lamaran');
          expect(
            find.text('Perubahan hanya dapat dilakukan saat online'),
            findsOneWidget,
          );
          await capture('14-mode-offline');
          applications.clear();
          serverDown = false;
          network.add(true);
          await tester.pumpAndSettle();
          expect(db.applications, isEmpty);
          await capture('15-sinkronisasi');
          await tester.tap(find.byTooltip('Mode gelap'));
          await tester.pumpAndSettle();
          expect(db.settings['theme_mode'], 'dark');
          await capture('16-mode-gelap');
          await tester.tap(find.byTooltip('Mode terang'));
          await tester.pumpAndSettle();
          await capture('17-mode-terang');
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          serverDown = true;
          await tester.pumpWidget(app());
          await tester.pumpAndSettle();
          expect(find.text('Dashboard'), findsWidgets);
          expect(find.text('Coba Lagi'), findsOneWidget);
          await capture('18-buka-ulang-server-mati');
          serverDown = false;
        }
        await tap('Profil');
        await tap('Logout');
        expect(db.token, isNull);
        expect(find.text('Masuk ke JobFinder'), findsOneWidget);
        if (!admin) await capture('19-logout');
      },
    );
  }
}
