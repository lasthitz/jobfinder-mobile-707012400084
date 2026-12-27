import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/lamaran.dart';
import '../models/lowongan.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import 'local_db.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;
  final LocalDb db;

  ApiService({http.Client? client, LocalDb? db})
    : client = client ?? http.Client(),
      db = db ?? LocalDb.instance;

  Future<String?> getToken() => db.getToken();

  Future<void> removeToken() => db.clearSession();

  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withToken) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw ApiException('Gagal terhubung ke server', 0);
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Terjadi kesalahan (kode ${response.statusCode})';
    if (response.statusCode == 401) {
      message = 'Login gagal atau sesi habis, silakan login ulang';
    } else if (response.statusCode == 403) {
      message = 'Anda tidak berhak melakukan tindakan ini';
    } else if (response.statusCode == 404) {
      message = 'Data tidak ditemukan';
    } else if (response.statusCode == 409) {
      message = 'Email sudah terdaftar';
    } else if (response.statusCode == 422) {
      message = 'Data tidak valid, periksa kembali isian';
    }
    if (data is Map && data['message'] == 'Unauthenticated.') {
      message = 'Sesi login habis, silakan login ulang';
    } else if (data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;
      message = errors.values.map((e) => (e as List).first).join('\n');
    } else if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    }
    throw ApiException(message, response.statusCode);
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String passwordConfirmation,
  ) async {
    await _send(
      () async => client.post(
        _url('/register'),
        headers: await _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      ),
    );
  }

  Future<User> login(String email, String password) async {
    final data = await _send(
      () async => client.post(
        _url('/login'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );
    final user = User.fromJson(data['user']);
    await db.saveSession(data['token'], user);
    return user;
  }

  Future<User> getMe() async {
    final data = await _send(
      () async =>
          client.get(_url('/me'), headers: await _headers(withToken: true)),
    );
    return User.fromJson(data['data']);
  }

  Future<void> logout() async {
    try {
      await _send(
        () async => client.post(
          _url('/logout'),
          headers: await _headers(withToken: true),
        ),
      );
    } finally {
      await removeToken();
    }
  }

  Future<List<Lowongan>> getLowongan() async {
    final data = await _send(
      () async => client.get(_url('/lowongan'), headers: await _headers()),
    );
    if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map((item) => Lowongan.fromJson(item))
          .toList();
    }
    throw ApiException('Format data lowongan dari server tidak sesuai', 200);
  }

  Future<Lowongan> getLowonganDetail(int id) async {
    final data = await _send(
      () async => client.get(_url('/lowongan/$id'), headers: await _headers()),
    );
    return Lowongan.fromJson(data['data']);
  }

  Future<Lowongan> createLowongan(
    String posisi,
    String perusahaan,
    String lokasiKerja, {
    String? deskripsi,
    int? gaji,
  }) async {
    final data = await _send(
      () async => client.post(
        _url('/lowongan'),
        headers: await _headers(withToken: true),
        body: jsonEncode({
          'posisi': posisi,
          'perusahaan': perusahaan,
          'lokasi_kerja': lokasiKerja,
          'deskripsi': deskripsi,
          'gaji': gaji,
        }),
      ),
    );
    return Lowongan.fromJson(data['data']);
  }

  Future<Lowongan> updateLowongan(
    int id,
    String posisi,
    String perusahaan,
    String lokasiKerja, {
    String? deskripsi,
    int? gaji,
  }) async {
    final data = await _send(
      () async => client.patch(
        _url('/lowongan/$id'),
        headers: await _headers(withToken: true),
        body: jsonEncode({
          'posisi': posisi,
          'perusahaan': perusahaan,
          'lokasi_kerja': lokasiKerja,
          'deskripsi': deskripsi,
          'gaji': gaji,
        }),
      ),
    );
    return Lowongan.fromJson(data['data']);
  }

  Future<void> deleteLowongan(int id) async {
    await _send(
      () async => client.delete(
        _url('/lowongan/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }

  Future<List<Lamaran>> getLamaran() async {
    final data = await _send(
      () async => client.get(
        _url('/lamaran'),
        headers: await _headers(withToken: true),
      ),
    );
    if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map((item) => Lamaran.fromJson(item))
          .toList();
    }
    throw ApiException('Format data lamaran dari server tidak sesuai', 200);
  }

  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? file,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));
    final headers = await _headers(withToken: true);
    headers.remove('Content-Type');
    request.headers.addAll(headers);
    request.fields.addAll(fields);
    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes('cv', file.bytes, filename: file.name),
      );
    }
    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<Lamaran> createLamaran(
    int lowonganId,
    String deskripsiLamaran, {
    UploadFile? cv,
  }) async {
    final data = await _send(
      () => _sendMultipart('/lamaran', {
        'lowongan_id': lowonganId.toString(),
        'deskripsi_lamaran': deskripsiLamaran,
      }, cv),
    );
    return Lamaran.fromJson(data['data']);
  }

  Future<Lamaran> updateLamaran(
    int id,
    int lowonganId,
    String deskripsiLamaran, {
    UploadFile? cv,
  }) async {
    final data = await _send(
      () => _sendMultipart('/lamaran/$id', {
        '_method': 'PATCH',
        'lowongan_id': lowonganId.toString(),
        'deskripsi_lamaran': deskripsiLamaran,
      }, cv),
    );
    return Lamaran.fromJson(data['data']);
  }

  Future<void> deleteLamaran(int id) async {
    await _send(
      () async => client.delete(
        _url('/lamaran/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }
}
