import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'models.dart';
import 'seed.dart';

/// Storage contract used by AppStore. Android uses SQLite; the browser uses local storage.
abstract class AppDb {
  factory AppDb() => kIsWeb ? WebDb() : SqlDb();

  Future<void> open();
  Future<void> reset();
  Future<String?> getSetting(String k);
  Future<void> setSetting(String k, String? v);
  Future<List<AppUser>> users();
  Future<List<Property>> props();
  Future<List<Req>> requests();
  Future<List<Note>> notes();
  Future<List<Expense>> expenses();
  Future<void> saveReq(Req r);
  Future<void> saveUser(AppUser u);
  Future<int> addNote(Note n);
  Future<void> updateNote(Note n);
  Future<int> addExpense(Expense e);
}

class _SeedRows {
  final Map<String, List<Map<String, Object?>>> tables;
  _SeedRows(this.tables);
  factory _SeedRows.build() {
    final s = Seed(DateTime.now());
    return _SeedRows({
      'properties': s.props().map((x) => x.toRow()).toList(),
      'users': s.users().map((x) => x.toRow()).toList(),
      'requests': s.requests().map((x) => x.toRow()).toList(),
      'notes': s.notes().map((x) => x.toRow()).toList(),
      'expenses': s.expenses().map((x) => x.toRow()).toList(),
    });
  }
}

/// SQLite database on Android. Schema v1.
class SqlDb implements AppDb {
  late Database db;

  @override
  Future<void> open() async {
    final dir = await getDatabasesPath();
    db = await openDatabase(p.join(dir, 'tenant_repair.db'), version: 1, onCreate: (d, v) async {
      await _schema(d);
      await _seed(d);
    });
  }

  Future<void> _schema(Database d) async {
    await d.execute('''CREATE TABLE users(id TEXT PRIMARY KEY, role TEXT NOT NULL, name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE,
      pass_hash TEXT NOT NULL, salt TEXT NOT NULL, skill TEXT, rating REAL, jobs INTEGER, prop_id TEXT, unit TEXT, lease TEXT,
      since TEXT NOT NULL, tint INTEGER)''');
    await d.execute('''CREATE TABLE properties(id TEXT PRIMARY KEY, name TEXT, address TEXT, city TEXT, units INTEGER,
      occupied INTEGER, rent INTEGER, photo TEXT)''');
    await d.execute('''CREATE TABLE requests(id INTEGER PRIMARY KEY, tenant_id TEXT NOT NULL REFERENCES users(id),
      prop_id TEXT NOT NULL REFERENCES properties(id), unit TEXT, room TEXT, cat TEXT, urgency TEXT, access TEXT, title TEXT, descr TEXT,
      status TEXT NOT NULL, tech_id TEXT REFERENCES users(id), reason TEXT, notes TEXT, estimate INTEGER, labor INTEGER, stars INTEGER,
      created TEXT NOT NULL, scheduled TEXT, done TEXT, photos TEXT, before_ph TEXT, after_ph TEXT, mats TEXT, history TEXT)''');
    await d.execute('CREATE INDEX idx_req_status ON requests(status)');
    await d.execute('''CREATE TABLE notes(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id TEXT NOT NULL, icon TEXT, kind TEXT, title TEXT,
      body TEXT, at TEXT NOT NULL, req_id INTEGER, unread INTEGER)''');
    await d.execute('CREATE INDEX idx_notes_user ON notes(user_id)');
    await d.execute('''CREATE TABLE expenses(id INTEGER PRIMARY KEY AUTOINCREMENT, prop_id TEXT NOT NULL, cat TEXT NOT NULL,
      amount INTEGER NOT NULL, at TEXT NOT NULL, req_id INTEGER)''');
    await d.execute('CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT)');
  }

  Future<void> _seed(DatabaseExecutor d) async {
    final b = d.batch();
    _SeedRows.build().tables.forEach((table, rows) {
      for (final r in rows) {
        b.insert(table, r);
      }
    });
    await b.commit(noResult: true);
  }

  @override
  Future<void> reset() async {
    await db.transaction((t) async {
      for (final tb in ['requests', 'notes', 'expenses', 'users', 'properties']) {
        await t.delete(tb);
      }
      await t.delete('settings', where: 'k = ?', whereArgs: ['session']);
      await _seed(t);
    });
  }

  @override
  Future<String?> getSetting(String k) async {
    final r = await db.query('settings', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  @override
  Future<void> setSetting(String k, String? v) async {
    if (v == null) {
      await db.delete('settings', where: 'k = ?', whereArgs: [k]);
    } else {
      await db.insert('settings', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  @override
  Future<List<AppUser>> users() async => (await db.query('users')).map(AppUser.fromRow).toList();
  @override
  Future<List<Property>> props() async => (await db.query('properties', orderBy: 'id')).map(Property.fromRow).toList();
  @override
  Future<List<Req>> requests() async => (await db.query('requests', orderBy: 'created DESC')).map(Req.fromRow).toList();
  @override
  Future<List<Note>> notes() async => (await db.query('notes', orderBy: 'at DESC')).map(Note.fromRow).toList();
  @override
  Future<List<Expense>> expenses() async => (await db.query('expenses', orderBy: 'at')).map(Expense.fromRow).toList();

  @override
  Future<void> saveReq(Req r) => db.insert('requests', r.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  @override
  Future<void> saveUser(AppUser u) => db.insert('users', u.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  @override
  Future<int> addNote(Note n) => db.insert('notes', n.toRow());
  @override
  Future<void> updateNote(Note n) => db.update('notes', n.toRow(), where: 'id = ?', whereArgs: [n.id]);
  @override
  Future<int> addExpense(Expense e) => db.insert('expenses', e.toRow());
}

/// Browser storage: each table is kept as a JSON list in local storage.
class WebDb implements AppDb {
  static const _tables = ['properties', 'users', 'requests', 'notes', 'expenses'];
  late SharedPreferences prefs;
  final Map<String, List<Map<String, Object?>>> t = {};
  Map<String, String> settings = {};

  String _key(String table) => 'tr_$table';

  @override
  Future<void> open() async {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_key('users')) == null) {
      await _seed();
    } else {
      for (final tb in _tables) {
        final raw = jsonDecode(prefs.getString(_key(tb)) ?? '[]') as List;
        t[tb] = raw.map((e) => Map<String, Object?>.from(e as Map)).toList();
      }
    }
    settings = Map<String, String>.from(jsonDecode(prefs.getString(_key('settings')) ?? '{}') as Map);
  }

  Future<void> _seed() async {
    t
      ..clear()
      ..addAll(_SeedRows.build().tables);
    var id = 1;
    for (final n in t['notes']!) {
      n['id'] = id++;
    }
    id = 1;
    for (final e in t['expenses']!) {
      e['id'] = id++;
    }
    for (final tb in _tables) {
      await _flush(tb);
    }
  }

  Future<void> _flush(String tb) => prefs.setString(_key(tb), jsonEncode(t[tb]));

  int _nextId(String tb) => t[tb]!.fold<int>(0, (a, r) => (r['id'] as int? ?? 0) > a ? r['id'] as int : a) + 1;

  void _upsert(String tb, Map<String, Object?> row) {
    final list = t[tb]!;
    final i = list.indexWhere((r) => r['id'] == row['id']);
    if (i < 0) {
      list.add(row);
    } else {
      list[i] = row;
    }
  }

  @override
  Future<void> reset() async {
    settings.remove('session');
    await prefs.setString(_key('settings'), jsonEncode(settings));
    await _seed();
  }

  @override
  Future<String?> getSetting(String k) async => settings[k];

  @override
  Future<void> setSetting(String k, String? v) async {
    if (v == null) {
      settings.remove(k);
    } else {
      settings[k] = v;
    }
    await prefs.setString(_key('settings'), jsonEncode(settings));
  }

  @override
  Future<List<AppUser>> users() async => t['users']!.map(AppUser.fromRow).toList();
  @override
  Future<List<Property>> props() async => (t['properties']!.map(Property.fromRow).toList())..sort((a, b) => a.id.compareTo(b.id));
  @override
  Future<List<Req>> requests() async => (t['requests']!.map(Req.fromRow).toList())..sort((a, b) => b.created.compareTo(a.created));
  @override
  Future<List<Note>> notes() async => (t['notes']!.map(Note.fromRow).toList())..sort((a, b) => b.at.compareTo(a.at));
  @override
  Future<List<Expense>> expenses() async => (t['expenses']!.map(Expense.fromRow).toList())..sort((a, b) => a.at.compareTo(b.at));

  @override
  Future<void> saveReq(Req r) async {
    _upsert('requests', r.toRow());
    await _flush('requests');
  }

  @override
  Future<void> saveUser(AppUser u) async {
    _upsert('users', u.toRow());
    await _flush('users');
  }

  @override
  Future<int> addNote(Note n) async {
    final id = _nextId('notes');
    t['notes']!.add({...n.toRow(), 'id': id});
    await _flush('notes');
    return id;
  }

  @override
  Future<void> updateNote(Note n) async {
    _upsert('notes', n.toRow());
    await _flush('notes');
  }

  @override
  Future<int> addExpense(Expense e) async {
    final id = _nextId('expenses');
    t['expenses']!.add({...e.toRow(), 'id': id});
    await _flush('expenses');
    return id;
  }
}
