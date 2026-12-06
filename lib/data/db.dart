import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'models.dart';
import 'seed.dart';

/// On-device SQLite database. Schema v1.
class AppDb {
  late Database db;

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
    final s = Seed(DateTime.now());
    final b = d.batch();
    for (final x in s.props()) {
      b.insert('properties', x.toRow());
    }
    for (final x in s.users()) {
      b.insert('users', x.toRow());
    }
    for (final x in s.requests()) {
      b.insert('requests', x.toRow());
    }
    for (final x in s.notes()) {
      b.insert('notes', x.toRow());
    }
    for (final x in s.expenses()) {
      b.insert('expenses', x.toRow());
    }
    await b.commit(noResult: true);
  }

  /// Wipes app data (keeps language/theme) and restores the sample data.
  Future<void> reset() async {
    await db.transaction((t) async {
      for (final tb in ['requests', 'notes', 'expenses', 'users', 'properties']) {
        await t.delete(tb);
      }
      await t.delete('settings', where: 'k = ?', whereArgs: ['session']);
      await _seed(t);
    });
  }

  Future<String?> getSetting(String k) async {
    final r = await db.query('settings', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  Future<void> setSetting(String k, String? v) async {
    if (v == null) {
      await db.delete('settings', where: 'k = ?', whereArgs: [k]);
    } else {
      await db.insert('settings', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<AppUser>> users() async => (await db.query('users')).map(AppUser.fromRow).toList();
  Future<List<Property>> props() async => (await db.query('properties', orderBy: 'id')).map(Property.fromRow).toList();
  Future<List<Req>> requests() async => (await db.query('requests', orderBy: 'created DESC')).map(Req.fromRow).toList();
  Future<List<Note>> notes() async => (await db.query('notes', orderBy: 'at DESC')).map(Note.fromRow).toList();
  Future<List<Expense>> expenses() async => (await db.query('expenses', orderBy: 'at')).map(Expense.fromRow).toList();

  Future<void> saveReq(Req r) => db.insert('requests', r.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> saveUser(AppUser u) => db.insert('users', u.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<int> addNote(Note n) => db.insert('notes', n.toRow());
  Future<void> updateNote(Note n) => db.update('notes', n.toRow(), where: 'id = ?', whereArgs: [n.id]);
  Future<int> addExpense(Expense e) => db.insert('expenses', e.toRow());
}
