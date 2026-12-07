import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/format.dart';
import 'db.dart';
import 'models.dart';
import 'seed.dart';

/// Single source of truth. Screens listen to it; every change is persisted to SQLite first.
class AppStore extends ChangeNotifier {
  final AppDb _db = AppDb();
  bool ready = false;
  Object? loadError;
  String lang = 'ar';
  ThemeMode themeMode = ThemeMode.system;
  bool pushOn = true, smsOn = false;
  AppUser? user;
  final Map<String, AppUser> users = {};
  final Map<String, Property> props = {};
  List<Req> reqs = [];
  List<Note> _notes = [];
  List<Expense> expenses = [];

  Role get role => user?.role ?? Role.tenant;
  String get uid => user?.id ?? '';
  String get ownerId => users.values.firstWhere((u) => u.role == Role.owner, orElse: () => users.values.first).id;
  String t(String k) => tr(k, lang);

  Future<void> init() async {
    loadError = null;
    ready = false;
    notifyListeners();
    try {
      await _db.open();
      lang = await _db.getSetting('lang') ?? 'ar';
      themeMode = switch (await _db.getSetting('theme')) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
      pushOn = (await _db.getSetting('push')) != '0';
      smsOn = (await _db.getSetting('sms')) == '1';
      await _load();
      final sid = await _db.getSetting('session');
      user = sid == null ? null : users[sid];
      ready = true;
    } catch (e) {
      loadError = e;
    }
    notifyListeners();
  }

  Future<void> _load() async {
    users..clear()..addEntries((await _db.users()).map((u) => MapEntry(u.id, u)));
    props..clear()..addEntries((await _db.props()).map((x) => MapEntry(x.id, x)));
    reqs = await _db.requests();
    _notes = await _db.notes();
    expenses = await _db.expenses();
  }

  Future<void> resetDemo() async {
    await _db.reset();
    await _load();
    user = null;
    notifyListeners();
  }

  // ---------- settings ----------
  Future<void> setLang(String l) async {
    lang = l;
    notifyListeners();
    await _db.setSetting('lang', l);
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    await _db.setSetting('theme', m == ThemeMode.dark ? 'dark' : m == ThemeMode.light ? 'light' : null);
  }

  Future<void> setPref(String k, bool v) async {
    if (k == 'push') pushOn = v; else smsOn = v;
    notifyListeners();
    await _db.setSetting(k, v ? '1' : '0');
  }

  // ---------- auth ----------
  static String normPhone(String s) => s.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^964'), '0');
  static bool validPhone(String s) => RegExp(r'^07[3-9]\d{8}$').hasMatch(normPhone(s));

  /// Returns an error key, or null on success.
  Future<String?> login(String phone, String pass) async {
    final ph = normPhone(phone);
    final u = users.values.where((x) => x.phone == ph).firstOr;
    if (u == null || hashPass(pass, u.salt) != u.passHash) return 'errCreds';
    await _startSession(u);
    return null;
  }

  Future<void> demoLogin(Role r) async {
    final id = {Role.tenant: 't1', Role.owner: 'o1', Role.tech: 'm1'}[r]!;
    await _startSession(users[id]!);
  }

  Future<String?> register(String name, String phone, String pass, Role role) async {
    final ph = normPhone(phone);
    if (users.values.any((x) => x.phone == ph)) return 'phoneTaken';
    final s = newSalt();
    final id = '${role.name[0]}${DateTime.now().millisecondsSinceEpoch}';
    final u = AppUser(
      id: id, role: role, name: Bi.same(name.trim()), phone: ph, passHash: hashPass(pass, s), salt: s, since: DateTime.now(),
      propId: role == Role.tenant ? 'p1' : null, unit: role == Role.tenant ? '8' : null, lease: role == Role.tenant ? '31/12/2027' : null,
      skill: role == Role.tech ? const Bi('صيانة عامة', 'General maintenance') : null, rating: role == Role.tech ? 5 : 0,
    );
    await _db.saveUser(u);
    users[id] = u;
    await _startSession(u);
    return null;
  }

  Future<void> _startSession(AppUser u) async {
    user = u;
    await _db.setSetting('session', u.id);
    notifyListeners();
  }

  Future<void> logout() async {
    user = null;
    await _db.setSetting('session', null);
    notifyListeners();
  }

  Future<void> rename(String name) async {
    if (user == null || name.trim().length < 3) return;
    user!.name = Bi.same(name.trim());
    await _db.saveUser(user!);
    notifyListeners();
  }

  // ---------- queries ----------
  Req? req(int id) => reqs.where((r) => r.id == id).firstOr;
  List<Req> get myRequests => reqs.where((r) => r.tenantId == uid).toList();
  List<Req> get myJobs => reqs.where((r) => r.techId == uid).toList();
  List<Note> get notes => _notes.where((n) => n.userId == uid).toList();
  int get unread => notes.where((n) => n.unread).length;
  List<AppUser> get techs => users.values.where((u) => u.role == Role.tech).toList();
  List<AppUser> tenantsOf(String pid) => users.values.where((u) => u.role == Role.tenant && u.propId == pid).toList()..sort((a, b) => a.unit!.compareTo(b.unit!));
  AppUser person(String id) => users[id]!;

  /// Spend per month for the last [n] months (oldest first).
  List<int> monthlySpend(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) {
      final m = DateTime(now.year, now.month - (n - 1 - i), 1);
      return expenses.where((e) => e.at.year == m.year && e.at.month == m.month).fold(0, (a, e) => a + e.amount);
    });
  }

  Map<String, int> spendBy(String Function(Expense) key, {int months = 12}) {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month - (months - 1), 1);
    final out = <String, int>{};
    for (final e in expenses.where((e) => !e.at.isBefore(from))) {
      out[key(e)] = (out[key(e)] ?? 0) + e.amount;
    }
    return out;
  }

  int spendYear(String pid) => spendBy((e) => e.propId)[pid] ?? 0;

  // ---------- notifications ----------
  Future<void> _notify(String userId, String icon, String kind, Bi title, Bi body, int? reqId) async {
    final n = Note(userId: userId, icon: icon, kind: kind, title: title, body: body, at: DateTime.now(), reqId: reqId);
    final id = await _db.addNote(n);
    _notes.insert(0, Note(id: id, userId: userId, icon: icon, kind: kind, title: title, body: body, at: n.at, reqId: reqId));
  }

  Future<void> markRead(Note n) async {
    if (!n.unread) return;
    n.unread = false;
    await _db.updateNote(n);
    notifyListeners();
  }

  Future<void> markAllRead() async {
    for (final n in notes.where((n) => n.unread)) {
      n.unread = false;
      await _db.updateNote(n);
    }
    notifyListeners();
  }

  // ---------- photos ----------
  /// Copies a picked photo into app storage. In the browser it is kept inline as a data URI.
  Future<String> storePhoto(XFile f) async {
    if (kIsWeb) {
      final bytes = await f.readAsBytes();
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    final ext = p.extension(f.path).isEmpty ? '.jpg' : p.extension(f.path);
    final dest = p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}$ext');
    await File(f.path).copy(dest);
    return dest;
  }

  // ---------- workflow ----------
  Future<void> _save(Req r, [String? status]) async {
    if (status != null) {
      r.status = status;
      r.history.add(HistoryEntry(status, DateTime.now()));
    }
    await _db.saveReq(r);
    notifyListeners();
  }

  Bi _t2(String ar, String en) => Bi(ar, en);
  Bi _title(Req r) => r.title;

  Future<int> submitRequest({required String room, required String cat, required String urgency, required String access,
      required String title, required String desc, required List<String> photos}) async {
    final u = user!;
    final id = reqs.isEmpty ? 1001 : reqs.map((r) => r.id).reduce((a, b) => a > b ? a : b) + 1;
    final now = DateTime.now();
    final r = Req(id: id, tenantId: u.id, propId: u.propId ?? 'p1', unit: u.unit ?? '1', room: room, cat: cat, urgency: urgency, access: access,
        title: Bi.same(title.trim()), desc: Bi.same(desc.trim()), status: 'pending', created: now, photos: photos,
        history: [HistoryEntry('submitted', now)]);
    await _db.saveReq(r);
    reqs.insert(0, r);
    final pr = props[r.propId]!;
    await _notify(ownerId, 'inbox', r.urgency == 'urgent' ? 'warn' : 'navy',
        _t2('بلاغ جديد من ${u.name.ar.split(' ').take(2).join(' ')}', 'New report from ${u.name.en.split(' ').take(2).join(' ')}'),
        _t2('${title.trim()} · ${pr.name.ar}، شقة ${r.unit}', '${title.trim()} · ${pr.name.en}, unit ${r.unit}'), id);
    await _notify(u.id, 'send', 'navy', _t2('تم استلام بلاغك', 'Your report was received'), _t2('${title.trim()} · TR-$id', '${title.trim()} · TR-$id'), id);
    notifyListeners();
    return id;
  }

  Future<void> approve(Req r, int estimate, String techId, DateTime when) async {
    r.estimate = estimate;
    r.techId = techId;
    r.scheduled = when;
    r.history.add(HistoryEntry('approved', DateTime.now()));
    await _save(r, 'assigned');
    final tc = person(techId);
    await _notify(r.tenantId, 'user-check', 'blue', _t2('وافق المالك وعيّن فنياً لطلبك', 'Owner approved and assigned a technician'),
        _t2('${tc.name.ar} · TR-${r.id}', '${tc.name.en} · TR-${r.id}'), r.id);
    await _notify(techId, 'briefcase', 'blue', _t2('مهمة جديدة بانتظار قبولك', 'New job awaiting your acceptance'),
        _t2('${_title(r).ar} · ${props[r.propId]!.name.ar}', '${_title(r).en} · ${props[r.propId]!.name.en}'), r.id);
    notifyListeners();
  }

  Future<void> reject(Req r, String reasonKey) async {
    r.reason = reasonKey;
    await _save(r, 'rejected');
    await _notify(r.tenantId, 'circle-x', 'warn', _t2('رفض المالك طلبك', 'Your request was declined'), Bi(tr(reasonKey, 'ar'), tr(reasonKey, 'en')), r.id);
    notifyListeners();
  }

  Future<void> accept(Req r) async {
    await _save(r, 'accepted');
    await _notify(r.tenantId, 'user-check', 'blue', _t2('قبل الفني مهمتك', 'The technician accepted your job'),
        Bi('${fmtWhen(r.scheduled, 'ar')} · TR-${r.id}', '${fmtWhen(r.scheduled, 'en')} · TR-${r.id}'), r.id);
    notifyListeners();
  }

  Future<void> decline(Req r) async {
    r.techId = null;
    r.history.removeWhere((h) => h.status == 'assigned');
    r.status = 'approved';
    await _db.saveReq(r);
    await _notify(ownerId, 'undo-2', 'warn', _t2('اعتذر الفني عن مهمة', 'A technician declined a job'), _t2('${_title(r).ar} · TR-${r.id}', '${_title(r).en} · TR-${r.id}'), r.id);
    notifyListeners();
  }

  Future<void> start(Req r) async {
    await _save(r, 'progress');
    await _notify(r.tenantId, 'wrench', 'blue', _t2('بدأ الفني العمل على طلبك', 'The technician started work'), _t2('TR-${r.id}', 'TR-${r.id}'), r.id);
    notifyListeners();
  }

  Future<void> update(Req r) => _save(r);

  Future<void> finish(Req r) async {
    r.done = DateTime.now();
    await _save(r, 'review');
    final tot = fmtNum(r.total);
    await _notify(ownerId, 'receipt', 'navy', _t2('التكلفة النهائية جاهزة للمراجعة', 'Final cost ready for review'),
        _t2('${_title(r).ar} · $tot د.ع', '${_title(r).en} · $tot IQD'), r.id);
    await _notify(r.tenantId, 'wrench', 'blue', _t2('أنهى الفني العمل على طلبك', 'The technician finished your repair'),
        _t2('بانتظار اعتماد المالك · TR-${r.id}', 'Awaiting owner approval · TR-${r.id}'), r.id);
    notifyListeners();
  }

  Future<void> close(Req r) async {
    await _save(r, 'completed');
    final e = Expense(propId: r.propId, cat: r.cat, amount: r.total, at: DateTime.now(), reqId: r.id);
    final id = await _db.addExpense(e);
    expenses.add(Expense(id: id, propId: e.propId, cat: e.cat, amount: e.amount, at: e.at, reqId: e.reqId));
    final tot = fmtNum(r.total);
    await _notify(r.tenantId, 'circle-check', 'ok', _t2('اكتمل إصلاح طلبك', 'Your repair is complete'),
        _t2('التكلفة النهائية $tot د.ع · تحمّلها المالك', 'Final cost $tot IQD · covered by owner'), r.id);
    if (r.techId != null) {
      await _notify(r.techId!, 'circle-check', 'ok', _t2('اعتمد المالك التكلفة', 'Owner approved the cost'), _t2('$tot د.ع · TR-${r.id}', '$tot IQD · TR-${r.id}'), r.id);
    }
    notifyListeners();
  }

  Future<void> remind(Req r) async {
    if (r.techId == null) return;
    await _notify(r.techId!, 'bell-ring', 'warn', _t2('تذكير من المالك', 'Reminder from the owner'), _t2('${_title(r).ar} · TR-${r.id}', '${_title(r).en} · TR-${r.id}'), r.id);
  }

  Future<void> query(Req r, String text) async {
    if (r.techId == null) return;
    await _notify(r.techId!, 'message-square', 'navy', _t2('استفسار من المالك عن التكلفة', 'Owner asked about the cost'), Bi.same(text), r.id);
  }

  Future<void> rate(Req r, int stars) async {
    r.stars = stars;
    await _save(r);
  }
}
