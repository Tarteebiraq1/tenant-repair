import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'models.dart';

String hashPass(String pass, String salt) => sha256.convert(utf8.encode('$salt::$pass')).toString();
String newSalt() {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(12, (_) => r.nextInt(256)));
}

const demoPassword = '123456';

/// Realistic Iraqi sample data, dated relative to the first launch.
class Seed {
  final DateTime now;
  Seed(this.now);
  DateTime d(int daysAgo, int h, int m) {
    final x = now.subtract(Duration(days: daysAgo));
    return DateTime(x.year, x.month, x.day, h, m);
  }

  DateTime ahead(int days, int h, int m) {
    final x = now.add(Duration(days: days));
    return DateTime(x.year, x.month, x.day, h, m);
  }

  List<Property> props() => const [
        Property('p1', Bi('عمارة الياسمين', 'Al-Yasmeen Building'), Bi('حي الجامعة، الحلة، بابل', 'Al-Jamiaa District, Hillah, Babylon'), Bi('الحلة', 'Hillah'), 8, 7, 350000, 'b1'),
        Property('p2', Bi('مجمع دجلة السكني', 'Dijla Residential Complex'), Bi('الكرادة داخل، بغداد', 'Karrada Dakhil, Baghdad'), Bi('بغداد', 'Baghdad'), 12, 11, 600000, 'b2'),
        Property('p3', Bi('عمارة المنصور', 'Al-Mansour Building'), Bi('حي المنصور، بغداد', 'Al-Mansour District, Baghdad'), Bi('بغداد', 'Baghdad'), 6, 5, 750000, 'b3'),
      ];

  List<AppUser> users() {
    AppUser u(String id, Role role, String ar, String en, String phone,
        {Bi? skill, double rating = 0, int jobs = 0, String? prop, String? unit, String? lease, required DateTime since, int tint = 0}) {
      final s = newSalt();
      return AppUser(id: id, role: role, name: Bi(ar, en), phone: phone, passHash: hashPass(demoPassword, s), salt: s, skill: skill,
          rating: rating, jobs: jobs, propId: prop, unit: unit, lease: lease, since: since, tint: tint);
    }

    return [
      u('t1', Role.tenant, 'زينب علي حسين', 'Zainab Ali Hussein', '07704128835', prop: 'p1', unit: '4', lease: '28/02/2027', since: DateTime(2025, 3)),
      u('t2', Role.tenant, 'أحمد سلمان داود', 'Ahmed Salman Dawood', '07812204419', prop: 'p2', unit: '7', lease: '31/08/2027', since: DateTime(2024, 9), tint: 1),
      u('t3', Role.tenant, 'مريم كريم جاسم', 'Maryam Karim Jasim', '07503381172', prop: 'p2', unit: '3', lease: '31/12/2026', since: DateTime(2026, 1), tint: 2),
      u('t4', Role.tenant, 'يوسف عادل حمزة', 'Yousif Adel Hamza', '07729056610', prop: 'p3', unit: '2', lease: '31/05/2027', since: DateTime(2025, 6), tint: 3),
      u('t5', Role.tenant, 'نور الهدى قاسم', 'Noor Al-Huda Qasim', '07831142290', prop: 'p1', unit: '6', lease: '31/10/2027', since: DateTime(2024, 11), tint: 1),
      u('t6', Role.tenant, 'سجاد رعد إبراهيم', 'Sajjad Raad Ibrahim', '07716403358', prop: 'p2', unit: '10', lease: '31/03/2027', since: DateTime(2025, 4), tint: 2),
      u('t7', Role.tenant, 'حسين مهدي عبيد', 'Hussein Mahdi Obaid', '07805579024', prop: 'p1', unit: '2', lease: '30/06/2027', since: DateTime(2025, 7), tint: 3),
      u('o1', Role.owner, 'حيدر عبد الكريم الجبوري', 'Haider Abdulkareem Al-Jubouri', '07701002244', since: DateTime(2024, 1)),
      u('m1', Role.tech, 'مصطفى كاظم الشمري', 'Mustafa Kadhim Al-Shammari', '07723308841', skill: const Bi('سباكة وكهرباء', 'Plumbing & electrical'), rating: 4.9, jobs: 132, since: DateTime(2024, 5), tint: 1),
      u('m2', Role.tech, 'علي جبار الخفاجي', 'Ali Jabbar Al-Khafaji', '07816620193', skill: const Bi('كهرباء', 'Electrical'), rating: 4.8, jobs: 97, since: DateTime(2024, 8), tint: 2),
      u('m3', Role.tech, 'حسن فاضل الربيعي', 'Hassan Fadhil Al-Rubaie', '07502217764', skill: const Bi('تبريد وتكييف', 'AC & cooling'), rating: 4.7, jobs: 118, since: DateTime(2024, 6), tint: 3),
      u('m4', Role.tech, 'عباس ناصر العبيدي', 'Abbas Nasser Al-Obaidi', '07734981250', skill: const Bi('نجارة وصبغ', 'Carpentry & paint'), rating: 4.6, jobs: 64, since: DateTime(2025, 2)),
    ];
  }

  List<Req> requests() {
    MaterialItem m(String ar, String en, int q, int p) => MaterialItem(Bi(ar, en), q, p);
    List<HistoryEntry> h(List<List<Object>> x) => x.map((e) => HistoryEntry(e[0] as String, e[1] as DateTime)).toList();
    return [
      Req(id: 1051, tenantId: 't1', propId: 'p1', unit: '4', room: 'bedroom', cat: 'ac', urgency: 'normal',
          title: const Bi('المكيف لا يبرّد بشكل كافٍ', 'Split AC isn’t cooling enough'),
          desc: const Bi('جهاز السبلت في غرفة النوم يعمل لكن الهواء فاتر منذ ثلاثة أيام، ويصدر صوت طقطقة عند التشغيل.', 'The bedroom split unit runs but blows lukewarm air for three days now, and clicks when it starts.'),
          status: 'pending', created: d(0, 10, 5), photos: ['asset:ac', 'asset:ac2'], history: h([['submitted', d(0, 10, 5)]])),
      Req(id: 1048, tenantId: 't1', propId: 'p1', unit: '4', room: 'kitchen', cat: 'plumbing', urgency: 'urgent',
          title: const Bi('تسرّب ماء تحت مغسلة المطبخ', 'Water leak under the kitchen sink'),
          desc: const Bi('يتجمع الماء في الخزانة تحت المغسلة بعد كل استخدام، والخشب بدأ ينتفخ.', 'Water pools in the cabinet under the sink after every use, and the wood is starting to swell.'),
          status: 'progress', techId: 'm1', estimate: 60000, created: d(2, 9, 20), scheduled: ahead(0, 16, 0),
          photos: ['asset:sink', 'asset:sink2', 'asset:pipe'], before: ['asset:sink'],
          mats: [m('وصلة مرنة ½ إنش', 'Flexible hose ½″', 2, 4500), m('شريط تفلون', 'PTFE tape', 1, 1500)],
          history: h([['submitted', d(2, 9, 20)], ['approved', d(2, 11, 2)], ['assigned', d(2, 11, 3)], ['accepted', d(2, 12, 40)], ['progress', d(0, 9, 5)]])),
      Req(id: 1050, tenantId: 't2', propId: 'p2', unit: '7', room: 'bathroom', cat: 'appliances', urgency: 'urgent', access: 'evening',
          title: const Bi('سخان الماء لا يسخّن', 'Water heater not heating'),
          desc: const Bi('السخان الكهربائي يعمل ومؤشره مضاء لكن الماء يبقى بارداً تماماً منذ الأمس.', 'The electric heater is on and its light is lit, but the water has stayed cold since yesterday.'),
          status: 'pending', created: d(1, 19, 40), photos: ['asset:heater'], history: h([['submitted', d(1, 19, 40)]])),
      Req(id: 1049, tenantId: 't3', propId: 'p2', unit: '3', room: 'other', cat: 'carpentry', urgency: 'normal',
          title: const Bi('قفل الباب الرئيسي مكسور', 'Front door lock is broken'),
          desc: const Bi('المفتاح يدور دون أن يفتح القفل، ونضطر لترك الباب مغلقاً من الداخل فقط.', 'The key turns without engaging the lock; we can only lock it from inside.'),
          status: 'assigned', techId: 'm4', estimate: 45000, created: d(1, 8, 15), scheduled: ahead(1, 10, 0), photos: ['asset:door'],
          history: h([['submitted', d(1, 8, 15)], ['approved', d(1, 9, 30)], ['assigned', d(1, 9, 31)]])),
      Req(id: 1047, tenantId: 't7', propId: 'p1', unit: '2', room: 'bathroom', cat: 'plumbing', urgency: 'normal',
          title: const Bi('انسداد مصرف الحمام', 'Blocked bathroom drain'),
          desc: const Bi('الماء ينزل ببطء شديد في أرضية الحمام وتخرج رائحة كريهة من المصرف.', 'Water drains very slowly from the bathroom floor and there is a bad smell from the drain.'),
          status: 'assigned', techId: 'm1', estimate: 30000, created: d(1, 14, 10), scheduled: ahead(0, 19, 30), photos: ['asset:drain'],
          history: h([['submitted', d(1, 14, 10)], ['approved', d(1, 15, 0)], ['assigned', d(0, 9, 12)]])),
      Req(id: 1045, tenantId: 't4', propId: 'p3', unit: '2', room: 'bathroom', cat: 'plumbing', urgency: 'urgent',
          title: const Bi('رطوبة وتقشّر في سقف الحمام', 'Damp and peeling on bathroom ceiling'),
          desc: const Bi('بقعة رطوبة تتوسع في السقف وبدأ الصبغ يتساقط، يبدو أن التسرب من الشقة العلوية.', 'A spreading damp patch on the ceiling with flaking paint — seems to leak from the unit above.'),
          status: 'review', techId: 'm1', estimate: 120000, labor: 60000, created: d(5, 17, 30), done: d(1, 15, 20),
          photos: ['asset:damp', 'asset:damp2'], before: ['asset:damp'], after: ['asset:ceil'],
          mats: [m('أنبوب PPR قطر 25 ملم', 'PPR pipe 25 mm', 3, 6000), m('مادة عزل مائي', 'Waterproofing compound', 1, 32000), m('صبغ مقاوم للرطوبة (غالون)', 'Damp-proof paint (gallon)', 1, 30000)],
          notes: const Bi('تم استبدال أنبوب التغذية التالف في الشقة العلوية، وعزل السقف وصبغه بصبغ مقاوم للرطوبة. يُنصح بفحص بعد شهر.', 'Replaced the damaged supply pipe in the unit above, sealed and repainted the ceiling with damp-proof paint. Recommend a check in one month.'),
          history: h([['submitted', d(5, 17, 30)], ['approved', d(5, 18, 5)], ['assigned', d(5, 18, 6)], ['accepted', d(4, 8, 40)], ['progress', d(3, 10, 0)], ['review', d(1, 15, 20)]])),
      Req(id: 1040, tenantId: 't5', propId: 'p1', unit: '6', room: 'kitchen', cat: 'plumbing', urgency: 'normal',
          title: const Bi('استبدال خلاط المطبخ', 'Kitchen mixer tap replacement'), desc: const Bi('الخلاط يقطّر باستمرار حتى عند إغلاقه.', 'The mixer drips constantly even when closed.'),
          status: 'completed', techId: 'm1', estimate: 60000, labor: 15000, stars: 5, created: d(10, 11, 0), done: d(8, 13, 45),
          photos: ['asset:tap'], before: ['asset:tap'], after: ['asset:tap2'], mats: [m('خلاط مطبخ', 'Kitchen mixer tap', 1, 42000)],
          notes: const Bi('تم تركيب خلاط جديد مع وصلات جديدة.', 'Fitted a new mixer with new hoses.'),
          history: h([['submitted', d(10, 11, 0)], ['approved', d(10, 12, 10)], ['assigned', d(10, 12, 11)], ['accepted', d(10, 14, 0)], ['progress', d(8, 10, 0)], ['review', d(8, 11, 30)], ['completed', d(8, 13, 45)]])),
      Req(id: 1038, tenantId: 't6', propId: 'p2', unit: '10', room: 'bedroom', cat: 'electrical', urgency: 'urgent',
          title: const Bi('انقطاع الكهرباء عن غرفة النوم', 'No power in the bedroom'), desc: const Bi('لا كهرباء في غرفة النوم فقط عند التحويل على المولدة.', 'No power in the bedroom only when switched to the generator line.'),
          status: 'rejected', reason: 'rr2', created: d(12, 21, 15), photos: ['asset:socket'], history: h([['submitted', d(12, 21, 15)], ['rejected', d(11, 9, 0)]])),
      Req(id: 1036, tenantId: 't2', propId: 'p2', unit: '7', room: 'living', cat: 'ac', urgency: 'normal',
          title: const Bi('تعبئة غاز السبلت', 'Split AC gas refill'), desc: const Bi('التبريد ضعيف.', 'Weak cooling.'),
          status: 'completed', techId: 'm3', estimate: 80000, labor: 35000, stars: 5, created: d(20, 13, 0), done: d(18, 16, 20),
          photos: ['asset:ac'], before: ['asset:ac'], after: ['asset:ac2'], mats: [m('غاز فريون R410A', 'R410A refrigerant', 1, 40000)],
          notes: const Bi('تم إصلاح تسرب بسيط وتعبئة الغاز.', 'Fixed a small leak and refilled the gas.'),
          history: h([['submitted', d(20, 13, 0)], ['approved', d(20, 14, 0)], ['assigned', d(20, 14, 1)], ['accepted', d(19, 9, 0)], ['progress', d(18, 10, 0)], ['review', d(18, 14, 0)], ['completed', d(18, 16, 20)]])),
      Req(id: 1033, tenantId: 't1', propId: 'p1', unit: '4', room: 'living', cat: 'electrical', urgency: 'urgent',
          title: const Bi('شرارة من مقبس الكهرباء في الصالة', 'Sparking wall socket in the living room'),
          desc: const Bi('ظهرت شرارة وصوت فرقعة عند توصيل المكواة، وأصبح المقبس ساخناً.', 'A spark and a pop when plugging in the iron; the socket is now hot.'),
          status: 'completed', techId: 'm2', estimate: 40000, labor: 25000, stars: 5, created: d(17, 20, 5), done: d(15, 14, 10),
          photos: ['asset:socket'], before: ['asset:socket'], after: ['asset:socket2'],
          mats: [m('مقبس كهربائي مزدوج', 'Double wall socket', 1, 8500), m('علبة تثبيت', 'Back box', 1, 4000)],
          notes: const Bi('تم استبدال المقبس والأسلاك المحترقة وفحص القاطع.', 'Replaced the socket and burnt wiring, and tested the breaker.'),
          history: h([['submitted', d(17, 20, 5)], ['approved', d(17, 20, 40)], ['assigned', d(17, 20, 41)], ['accepted', d(16, 9, 0)], ['progress', d(15, 10, 0)], ['review', d(15, 12, 30)], ['completed', d(15, 14, 10)]])),
    ];
  }

  List<Note> notes() => [
        Note(userId: 't1', icon: 'wrench', kind: 'blue', title: const Bi('بدأ مصطفى العمل على طلبك', 'Mustafa started work on your request'), body: const Bi('تسرّب ماء تحت مغسلة المطبخ · TR-1048', 'Water leak under the kitchen sink · TR-1048'), at: d(0, 9, 5), reqId: 1048),
        Note(userId: 't1', icon: 'send', kind: 'navy', title: const Bi('تم استلام بلاغك', 'Your report was received'), body: const Bi('المكيف لا يبرّد بشكل كافٍ · TR-1051', 'Split AC isn’t cooling enough · TR-1051'), at: d(0, 10, 5), reqId: 1051),
        Note(userId: 't1', icon: 'user-check', kind: 'blue', title: const Bi('تم تعيين فني لطلبك', 'A technician was assigned'), body: const Bi('مصطفى كاظم · سباكة وكهرباء', 'Mustafa Kadhim · Plumbing & electrical'), at: d(2, 11, 3), reqId: 1048, unread: false),
        Note(userId: 't1', icon: 'circle-check', kind: 'ok', title: const Bi('اكتمل إصلاح المقبس الكهربائي', 'Socket repair completed'), body: const Bi('التكلفة النهائية 37,500 د.ع · تحمّلها المالك', 'Final cost 37,500 IQD · covered by owner'), at: d(15, 14, 10), reqId: 1033, unread: false),
        Note(userId: 'o1', icon: 'inbox', kind: 'warn', title: const Bi('بلاغ جديد من زينب علي', 'New report from Zainab Ali'), body: const Bi('المكيف لا يبرّد · عمارة الياسمين، شقة 4', 'AC not cooling · Al-Yasmeen, unit 4'), at: d(0, 10, 5), reqId: 1051),
        Note(userId: 'o1', icon: 'receipt', kind: 'navy', title: const Bi('التكلفة النهائية جاهزة للمراجعة', 'Final cost ready for review'), body: const Bi('رطوبة سقف الحمام · 140,000 د.ع', 'Bathroom ceiling damp · 140,000 IQD'), at: d(1, 15, 20), reqId: 1045),
        Note(userId: 'o1', icon: 'inbox', kind: 'warn', title: const Bi('بلاغ عاجل من أحمد سلمان', 'Urgent report from Ahmed Salman'), body: const Bi('سخان الماء لا يسخّن · مجمع دجلة، شقة 7', 'Water heater · Dijla, unit 7'), at: d(1, 19, 40), reqId: 1050, unread: false),
        Note(userId: 'o1', icon: 'wrench', kind: 'blue', title: const Bi('بدأ العمل على تسرّب المطبخ', 'Work started on the kitchen leak'), body: const Bi('مصطفى كاظم · عمارة الياسمين', 'Mustafa Kadhim · Al-Yasmeen'), at: d(0, 9, 5), reqId: 1048, unread: false),
        Note(userId: 'm1', icon: 'briefcase', kind: 'blue', title: const Bi('مهمة جديدة بانتظار قبولك', 'New job awaiting your acceptance'), body: const Bi('انسداد مصرف الحمام · عمارة الياسمين', 'Blocked bathroom drain · Al-Yasmeen'), at: d(0, 9, 12), reqId: 1047),
        Note(userId: 'm1', icon: 'circle-check', kind: 'ok', title: const Bi('اعتمد المالك تكلفة استبدال الخلاط', 'Owner approved the mixer tap cost'), body: const Bi('57,000 د.ع · TR-1040', '57,000 IQD · TR-1040'), at: d(8, 13, 45), reqId: 1040, unread: false),
      ];

  /// Twelve months of historical spend, spread over categories and properties.
  List<Expense> expenses() {
    const monthly = [290000, 240000, 330000, 395000, 520000, 610000, 410000, 685000, 520000, 305000, 467000, 112500];
    const cats = {'ac': .32, 'plumbing': .27, 'electrical': .18, 'carpentry': .11, 'painting': .08, 'appliances': .04};
    const props = ['p2', 'p1', 'p2', 'p1', 'p3', 'p2'];
    final out = <Expense>[];
    for (var i = 0; i < 12; i++) {
      final monthsAgo = 11 - i;
      final base = DateTime(now.year, now.month - monthsAgo, 1);
      var k = 0;
      cats.forEach((cat, w) {
        final day = monthsAgo == 0 ? 1 : 3 + k * 4;
        out.add(Expense(propId: props[(k + i) % props.length], cat: cat, amount: (monthly[i] * w / 500).round() * 500, at: DateTime(base.year, base.month, day, 12)));
        k++;
      });
    }
    return out;
  }
}
