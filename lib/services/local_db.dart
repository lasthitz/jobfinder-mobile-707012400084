import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/lamaran.dart';
import '../models/lowongan.dart';
import '../models/user.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'jobfinder.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            role TEXT NOT NULL,
            login_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE lowongan (
            id INTEGER PRIMARY KEY,
            posisi TEXT NOT NULL,
            perusahaan TEXT NOT NULL,
            lokasi_kerja TEXT NOT NULL,
            deskripsi TEXT,
            gaji INTEGER,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE lamaran (
            id INTEGER PRIMARY KEY,
            user_id INTEGER NOT NULL,
            lowongan_id INTEGER NOT NULL,
            deskripsi_lamaran TEXT NOT NULL,
            nama_cv TEXT,
            cv_url TEXT,
            lowongan_posisi TEXT,
            lowongan_perusahaan TEXT,
            user_name TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert('session', {
      'id': 1,
      'token': token,
      ...user.toMap(),
      'login_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : rows.first['token'] as String;
  }

  Future<User?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  Future<void> updateSessionUser(User user) async {
    final db = await database;
    await db.update('session', user.toMap(), where: 'id = 1');
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('session');
      await txn.delete('lamaran');
      await txn.delete(
        'settings',
        where: 'key = ?',
        whereArgs: ['last_sync_lamaran'],
      );
    });
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> deleteSetting(String key) async {
    final db = await database;
    await db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> saveLowongan(Lowongan lowongan) async {
    final db = await database;
    await db.insert(
      'lowongan',
      lowongan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Lowongan>> getLowongan() async {
    final db = await database;
    final rows = await db.query('lowongan', orderBy: 'created_at DESC');
    return rows.map(Lowongan.fromMap).toList();
  }

  Future<Lowongan?> getLowonganById(int id) async {
    final db = await database;
    final rows = await db.query('lowongan', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Lowongan.fromMap(rows.first);
  }

  Future<void> updateLowongan(Lowongan lowongan) async {
    final db = await database;
    await db.update(
      'lowongan',
      lowongan.toMap(),
      where: 'id = ?',
      whereArgs: [lowongan.id],
    );
  }

  Future<void> deleteLowongan(int id) async {
    final db = await database;
    await db.delete('lowongan', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceLowongan(
    List<Lowongan> lowongan, {
    String? syncedAt,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('lowongan');
      final batch = txn.batch();
      for (final item in lowongan) {
        batch.insert('lowongan', item.toMap());
      }
      if (syncedAt != null) {
        batch.insert('settings', {
          'key': 'last_sync_lowongan',
          'value': syncedAt,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveLamaran(Lamaran lamaran, {int? sessionUserId}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (sessionUserId != null && !await _sameUser(txn, sessionUserId)) return;
      await txn.insert(
        'lamaran',
        lamaran.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<bool> _sameUser(Transaction txn, int userId) async {
    final rows = await txn.query(
      'session',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return rows.isNotEmpty;
  }

  Future<List<Lamaran>> getLamaran() async {
    final db = await database;
    final rows = await db.query('lamaran', orderBy: 'created_at DESC');
    return rows.map(Lamaran.fromMap).toList();
  }

  Future<Lamaran?> getLamaranById(int id) async {
    final db = await database;
    final rows = await db.query('lamaran', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Lamaran.fromMap(rows.first);
  }

  Future<void> updateLamaran(Lamaran lamaran) async {
    final db = await database;
    await db.update(
      'lamaran',
      lamaran.toMap(),
      where: 'id = ?',
      whereArgs: [lamaran.id],
    );
  }

  Future<void> deleteLamaran(int id) async {
    final db = await database;
    await db.delete('lamaran', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceLamaran(
    List<Lamaran> lamaran, {
    String? syncedAt,
    int? sessionUserId,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (sessionUserId != null && !await _sameUser(txn, sessionUserId)) return;
      await txn.delete('lamaran');
      final batch = txn.batch();
      for (final item in lamaran) {
        batch.insert('lamaran', item.toMap());
      }
      if (syncedAt != null) {
        batch.insert('settings', {
          'key': 'last_sync_lamaran',
          'value': syncedAt,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }
}
