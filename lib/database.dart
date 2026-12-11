import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'models.dart';

/// The one database object used by every screen (assigned during startup).
late final AppDatabase db;

String _hashPassword((String, String) input) {
  final salt = input.$1;
  final password = input.$2;
  List<int> bytes = utf8.encode('$salt:$password');
  for (var i = 0; i < 10000; i++) {
    bytes = sha256.convert(bytes).bytes;
  }
  return base64Encode(bytes);
}

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  /// Android uses sqflite's native engine. Windows/Linux and host tests use FFI.
  static Future<AppDatabase> open([
    String? path,
    bool desktopIsolate = true,
  ]) async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = desktopIsolate
          ? databaseFactoryFfi
          : databaseFactoryFfiNoIsolate;
    }
    path ??= join(await getDatabasesPath(), 'styles.db');
    final database = await openDatabase(
      path,
      version: 2,
      onConfigure: (database) => database.execute('PRAGMA foreign_keys=ON'),
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
    return AppDatabase._(database);
  }

  static Future<void> _createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        aesthetic TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE outfits(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        image BLOB NOT NULL,
        thumbnail BLOB NOT NULL,
        sample_key TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_outfits_user ON outfits(user_id, category, id DESC)',
    );
    await database.execute('''
      CREATE UNIQUE INDEX idx_outfits_sample
      ON outfits(user_id, sample_key) WHERE sample_key IS NOT NULL
    ''');
    await database.execute(
      'CREATE TABLE app_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
  }

  static Future<void> _upgradeSchema(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await database.execute('ALTER TABLE outfits ADD COLUMN thumbnail BLOB');
      await database.execute('ALTER TABLE outfits ADD COLUMN sample_key TEXT');
      await database.execute('UPDATE outfits SET thumbnail = image');
      await database.execute(
        'CREATE UNIQUE INDEX idx_outfits_sample ON outfits(user_id, sample_key) '
        'WHERE sample_key IS NOT NULL',
      );
      await database.execute(
        'CREATE TABLE app_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
      );
    }
  }

  Future<void> close() => _db.close();

  static String _newSalt() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  static bool _same(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }

  static final _emailRegExp = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<User> register(String email, String password) async {
    email = email.trim().toLowerCase();
    if (!_emailRegExp.hasMatch(email)) {
      throw const AuthException('Please enter a valid email.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    final existing = await _db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AuthException('That email is already registered.');
    }

    final salt = _newSalt();
    // The 10,000-round hash runs in a worker isolate, not the UI isolate.
    final hash = await compute(_hashPassword, (salt, password));
    try {
      final id = await _db.insert('users', {
        'email': email,
        'password_hash': hash,
        'salt': salt,
        'aesthetic': null,
        'created_at': DateTime.now().toIso8601String(),
      });
      return User(id, email, null);
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const AuthException('That email is already registered.');
      }
      rethrow;
    }
  }

  Future<User> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Wrong email or password.');
    }
    final row = rows.first;
    final hash = await compute(_hashPassword, (
      row['salt']! as String,
      password,
    ));
    if (!_same(hash, row['password_hash']! as String)) {
      throw const AuthException('Wrong email or password.');
    }
    return User(row['id']! as int, email, row['aesthetic'] as String?);
  }

  Future<void> setAesthetic(int userId, String aestheticId) async {
    if (aestheticById(aestheticId) == null) {
      throw ArgumentError('Unknown aesthetic $aestheticId');
    }
    await _db.update(
      'users',
      {'aesthetic': aestheticId},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> addOutfit({
    required int userId,
    required String category,
    required String title,
    String notes = '',
    required Uint8List image,
    Uint8List? thumbnail,
    String? sampleKey,
  }) {
    return _db.insert('outfits', {
      'user_id': userId,
      'category': category,
      'title': title.trim().isEmpty ? 'Untitled fit' : title.trim(),
      'notes': notes.trim(),
      'image': image,
      'thumbnail': thumbnail ?? image,
      'sample_key': sampleKey,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Original lab API, retained for tests and database-inspection exercises.
  Future<List<Outfit>> outfits(int userId, {String? category}) async {
    final rows = await _db.query(
      'outfits',
      where: category == null ? 'user_id = ?' : 'user_id = ? AND category = ?',
      whereArgs: category == null ? [userId] : [userId, category],
      orderBy: 'id DESC',
    );
    return rows.map(_outfitFromRow).toList(growable: false);
  }

  /// View-screen API: metadata plus a small thumbnail, never the original BLOB.
  Future<List<OutfitPreview>> outfitPreviews(
    int userId, {
    String? category,
  }) async {
    final rows = await _db.query(
      'outfits',
      columns: [
        'id',
        'user_id',
        'category',
        'title',
        'notes',
        'created_at',
        'sample_key',
        'COALESCE(thumbnail, image) AS preview_image',
      ],
      where: category == null ? 'user_id = ?' : 'user_id = ? AND category = ?',
      whereArgs: category == null ? [userId] : [userId, category],
      orderBy: 'id DESC',
    );
    return rows
        .map((row) {
          return OutfitPreview(
            id: row['id']! as int,
            userId: row['user_id']! as int,
            category: row['category']! as String,
            title: row['title']! as String,
            notes: row['notes']! as String,
            thumbnail: row['preview_image']! as Uint8List,
            createdAt: row['created_at']! as String,
            sampleKey: row['sample_key'] as String?,
          );
        })
        .toList(growable: false);
  }

  Future<Outfit?> outfit(int userId, int outfitId) async {
    final rows = await _db.query(
      'outfits',
      where: 'id = ? AND user_id = ?',
      whereArgs: [outfitId, userId],
      limit: 1,
    );
    return rows.isEmpty ? null : _outfitFromRow(rows.first);
  }

  Outfit _outfitFromRow(Map<String, Object?> row) => Outfit(
    id: row['id']! as int,
    userId: row['user_id']! as int,
    category: row['category']! as String,
    title: row['title']! as String,
    notes: row['notes']! as String,
    image: row['image']! as Uint8List,
    createdAt: row['created_at']! as String,
    sampleKey: row['sample_key'] as String?,
  );

  Future<void> deleteOutfit(int userId, int outfitId) => _db.delete(
    'outfits',
    where: 'id = ? AND user_id = ?',
    whereArgs: [outfitId, userId],
  );

  Future<bool> samplesSeeded() async {
    final rows = await _db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: ['samples_v1'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Idempotent transaction. Existing users and user-created outfits are untouched.
  Future<void> seedSampleOutfits(int demoUserId, List<SampleOutfitSeed> seeds) {
    return _db.transaction((transaction) async {
      final marker = await transaction.query(
        'app_meta',
        where: 'key = ?',
        whereArgs: ['samples_v1'],
        limit: 1,
      );
      if (marker.isNotEmpty) return;

      await transaction.rawUpdate(
        'UPDATE users SET aesthetic = ? WHERE id = ? AND aesthetic IS NULL',
        ['rock_punk', demoUserId],
      );
      for (final seed in seeds) {
        await transaction.insert('outfits', {
          'user_id': demoUserId,
          'category': 'rock_punk',
          'title': seed.title,
          'notes': seed.notes,
          'image': seed.image,
          'thumbnail': seed.thumbnail,
          'sample_key': seed.key,
          'created_at': DateTime.now().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await transaction.insert('app_meta', {
        'key': 'samples_v1',
        'value': '4_original_offline_illustrations',
      });
    });
  }
}
