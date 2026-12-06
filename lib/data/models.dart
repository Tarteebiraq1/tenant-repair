import 'dart:convert';

/// Bilingual text. User-entered text uses the same value for both languages.
class Bi {
  final String ar, en;
  const Bi(this.ar, this.en);
  const Bi.same(String v) : ar = v, en = v;
  String of(String lang) => lang == 'ar' ? ar : en;
  Map<String, dynamic> toJson() => {'ar': ar, 'en': en};
  static Bi from(dynamic j) => j is Map ? Bi('${j['ar'] ?? ''}', '${j['en'] ?? ''}') : Bi.same('${j ?? ''}');
}

enum Role { tenant, owner, tech }

Role roleFrom(String s) => Role.values.firstWhere((r) => r.name == s, orElse: () => Role.tenant);

class AppUser {
  final String id;
  final Role role;
  Bi name;
  final String phone, passHash, salt;
  final Bi? skill;
  final double rating;
  final int jobs;
  final String? propId, unit, lease;
  final DateTime since;
  final int tint;
  AppUser({required this.id, required this.role, required this.name, required this.phone, required this.passHash, required this.salt,
      this.skill, this.rating = 0, this.jobs = 0, this.propId, this.unit, this.lease, required this.since, this.tint = 0});

  Map<String, Object?> toRow() => {
        'id': id, 'role': role.name, 'name': jsonEncode(name.toJson()), 'phone': phone, 'pass_hash': passHash, 'salt': salt,
        'skill': skill == null ? null : jsonEncode(skill!.toJson()), 'rating': rating, 'jobs': jobs, 'prop_id': propId,
        'unit': unit, 'lease': lease, 'since': since.toIso8601String(), 'tint': tint,
      };
  static AppUser fromRow(Map<String, Object?> r) => AppUser(
        id: r['id'] as String, role: roleFrom(r['role'] as String), name: Bi.from(jsonDecode(r['name'] as String)),
        phone: r['phone'] as String, passHash: r['pass_hash'] as String, salt: r['salt'] as String,
        skill: r['skill'] == null ? null : Bi.from(jsonDecode(r['skill'] as String)), rating: (r['rating'] as num?)?.toDouble() ?? 0,
        jobs: (r['jobs'] as int?) ?? 0, propId: r['prop_id'] as String?, unit: r['unit'] as String?, lease: r['lease'] as String?,
        since: DateTime.parse(r['since'] as String), tint: (r['tint'] as int?) ?? 0,
      );
}

class Property {
  final String id;
  final Bi name, address, city;
  final int units, occupied, rent;
  final String photo;
  const Property(this.id, this.name, this.address, this.city, this.units, this.occupied, this.rent, this.photo);
  Map<String, Object?> toRow() => {
        'id': id, 'name': jsonEncode(name.toJson()), 'address': jsonEncode(address.toJson()), 'city': jsonEncode(city.toJson()),
        'units': units, 'occupied': occupied, 'rent': rent, 'photo': photo,
      };
  static Property fromRow(Map<String, Object?> r) => Property(r['id'] as String, Bi.from(jsonDecode(r['name'] as String)),
      Bi.from(jsonDecode(r['address'] as String)), Bi.from(jsonDecode(r['city'] as String)), r['units'] as int, r['occupied'] as int,
      r['rent'] as int, r['photo'] as String);
}

class MaterialItem {
  final Bi name;
  final int qty, price;
  const MaterialItem(this.name, this.qty, this.price);
  int get total => qty * price;
  Map<String, dynamic> toJson() => {'n': name.toJson(), 'q': qty, 'p': price};
  static MaterialItem from(Map j) => MaterialItem(Bi.from(j['n']), j['q'] as int, j['p'] as int);
}

class HistoryEntry {
  final String status;
  final DateTime at;
  const HistoryEntry(this.status, this.at);
  Map<String, dynamic> toJson() => {'s': status, 'd': at.toIso8601String()};
  static HistoryEntry from(Map j) => HistoryEntry(j['s'] as String, DateTime.parse(j['d'] as String));
}

/// Workflow: pending → approved → assigned → accepted → progress → review → completed  (or rejected)
class Req {
  final int id;
  final String tenantId, propId, unit, room, cat, urgency, access;
  Bi title, desc;
  String status;
  String? techId, reason;
  Bi notes;
  int estimate, labor, stars;
  DateTime created;
  DateTime? scheduled, done;
  List<String> photos, before, after;
  List<MaterialItem> mats;
  List<HistoryEntry> history;

  Req({required this.id, required this.tenantId, required this.propId, required this.unit, required this.room, required this.cat,
      required this.urgency, this.access = 'afternoon', required this.title, required this.desc, required this.status, this.techId,
      this.reason, this.notes = const Bi.same(''), this.estimate = 0, this.labor = 0, this.stars = 0, required this.created, this.scheduled,
      this.done, List<String>? photos, List<String>? before, List<String>? after, List<MaterialItem>? mats, List<HistoryEntry>? history})
      : photos = photos ?? [], before = before ?? [], after = after ?? [], mats = mats ?? [], history = history ?? [];

  int get materialsTotal => mats.fold(0, (a, m) => a + m.total);
  int get total => labor + materialsTotal;
  bool get isActive => const ['pending', 'approved', 'assigned', 'accepted', 'progress', 'review'].contains(status);
  DateTime? at(String s) {
    for (final h in history.reversed) {
      if (h.status == s) return h.at;
    }
    return null;
  }

  Map<String, Object?> toRow() => {
        'id': id, 'tenant_id': tenantId, 'prop_id': propId, 'unit': unit, 'room': room, 'cat': cat, 'urgency': urgency, 'access': access,
        'title': jsonEncode(title.toJson()), 'descr': jsonEncode(desc.toJson()), 'status': status, 'tech_id': techId, 'reason': reason,
        'notes': jsonEncode(notes.toJson()), 'estimate': estimate, 'labor': labor, 'stars': stars, 'created': created.toIso8601String(),
        'scheduled': scheduled?.toIso8601String(), 'done': done?.toIso8601String(), 'photos': jsonEncode(photos),
        'before_ph': jsonEncode(before), 'after_ph': jsonEncode(after), 'mats': jsonEncode(mats.map((m) => m.toJson()).toList()),
        'history': jsonEncode(history.map((h) => h.toJson()).toList()),
      };

  static List<String> _ls(Object? v) => (jsonDecode((v as String?) ?? '[]') as List).map((e) => '$e').toList();
  static Req fromRow(Map<String, Object?> r) => Req(
        id: r['id'] as int, tenantId: r['tenant_id'] as String, propId: r['prop_id'] as String, unit: r['unit'] as String,
        room: r['room'] as String, cat: r['cat'] as String, urgency: r['urgency'] as String, access: (r['access'] as String?) ?? 'afternoon',
        title: Bi.from(jsonDecode(r['title'] as String)), desc: Bi.from(jsonDecode(r['descr'] as String)), status: r['status'] as String,
        techId: r['tech_id'] as String?, reason: r['reason'] as String?, notes: Bi.from(jsonDecode((r['notes'] as String?) ?? '""')),
        estimate: (r['estimate'] as int?) ?? 0, labor: (r['labor'] as int?) ?? 0, stars: (r['stars'] as int?) ?? 0,
        created: DateTime.parse(r['created'] as String),
        scheduled: r['scheduled'] == null ? null : DateTime.parse(r['scheduled'] as String),
        done: r['done'] == null ? null : DateTime.parse(r['done'] as String),
        photos: _ls(r['photos']), before: _ls(r['before_ph']), after: _ls(r['after_ph']),
        mats: (jsonDecode((r['mats'] as String?) ?? '[]') as List).map((e) => MaterialItem.from(e as Map)).toList(),
        history: (jsonDecode((r['history'] as String?) ?? '[]') as List).map((e) => HistoryEntry.from(e as Map)).toList(),
      );
}

class Note {
  final int? id;
  final String userId, icon, kind;
  final Bi title, body;
  final DateTime at;
  final int? reqId;
  bool unread;
  Note({this.id, required this.userId, required this.icon, required this.kind, required this.title, required this.body, required this.at, this.reqId, this.unread = true});
  Map<String, Object?> toRow() => {
        if (id != null) 'id': id, 'user_id': userId, 'icon': icon, 'kind': kind, 'title': jsonEncode(title.toJson()),
        'body': jsonEncode(body.toJson()), 'at': at.toIso8601String(), 'req_id': reqId, 'unread': unread ? 1 : 0,
      };
  static Note fromRow(Map<String, Object?> r) => Note(
        id: r['id'] as int?, userId: r['user_id'] as String, icon: r['icon'] as String, kind: r['kind'] as String,
        title: Bi.from(jsonDecode(r['title'] as String)), body: Bi.from(jsonDecode(r['body'] as String)),
        at: DateTime.parse(r['at'] as String), reqId: r['req_id'] as int?, unread: (r['unread'] as int?) == 1,
      );
}

/// A cost booked against a property (closed repairs + historical spend).
class Expense {
  final int? id;
  final String propId, cat;
  final int amount;
  final DateTime at;
  final int? reqId;
  const Expense({this.id, required this.propId, required this.cat, required this.amount, required this.at, this.reqId});
  Map<String, Object?> toRow() => {if (id != null) 'id': id, 'prop_id': propId, 'cat': cat, 'amount': amount, 'at': at.toIso8601String(), 'req_id': reqId};
  static Expense fromRow(Map<String, Object?> r) => Expense(id: r['id'] as int?, propId: r['prop_id'] as String, cat: r['cat'] as String,
      amount: r['amount'] as int, at: DateTime.parse(r['at'] as String), reqId: r['req_id'] as int?);
}
