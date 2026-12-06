import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../shell.dart';
import '../widgets.dart';
import 'common.dart';

Map<String, List<Req>> jobSets(List<Req> j) => {
      'new': j.where((r) => r.status == 'assigned').toList(),
      'prog': j.where((r) => ['accepted', 'progress'].contains(r.status)).toList(),
      'done': j.where((r) => ['review', 'completed'].contains(r.status)).toList(),
    };

class TechHome extends StatelessWidget {
  const TechHome({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final u = s.user!;
    final jobs = s.myJobs;
    final js = jobSets(jobs);
    final now = DateTime.now();
    final today = jobs.where((r) => r.isActive && r.scheduled != null && sameDay(r.scheduled!, now)).toList()..sort((a, b) => a.scheduled!.compareTo(b.scheduled!));
    final upcoming = jobs.where((r) => r.isActive && r.scheduled != null && r.scheduled!.isAfter(now)).toList()..sort((a, b) => a.scheduled!.compareTo(b.scheduled!));
    final logged = jobs.where((r) => ['review', 'completed'].contains(r.status) && r.done != null && r.done!.year == now.year && r.done!.month == now.month).fold<int>(0, (a, r) => a + r.labor);
    final next = upcoming.isEmpty ? null : upcoming.first;
    return TabPage([
      const GreetHeader(),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.t('earnings'), style: ts(13, c: Colors.white.withOpacity(.85))),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(text: fmtNum(logged), style: numStyle.copyWith(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1)),
              TextSpan(text: '  ${context.t('iqd')}', style: ts(16, w: FontWeight.w600, c: Colors.white.withOpacity(.85))),
            ]), style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Ic.star, size: 14, color: Colors.white),
              const SizedBox(width: 5),
              Text('${u.rating} ${context.t('rating')}', style: ts(13, c: Colors.white)),
              const SizedBox(width: 14),
              const Icon(Ic.badgeCheck, size: 14, color: Colors.white),
              const SizedBox(width: 5),
              Text('${u.jobs + js['done']!.where((r) => r.status == 'completed').length} ${context.t('jobsDone')}', style: ts(13, c: Colors.white)),
            ]),
            const SizedBox(height: 18),
            Glass(
              child: Row(children: [
                Text(context.t('nextJob'), style: ts(13, c: Colors.white)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(next == null ? '—' : '${fmtWhen(next.scheduled, s.lang)} · ${context.L(s.props[next.propId]!.name)}',
                      textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13.5, w: FontWeight.w600, c: Colors.white)),
                ),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      KpiGrid([
        Kpi(Ic.calendarClock, '${today.length}', context.t('todayJobs'), onTap: () => ShellScope.of(context).goTab('jobs', 'new')),
        Kpi(Ic.inbox, '${js['new']!.length}', context.t('awaitAccept'), tone: 'warn', onTap: () => ShellScope.of(context).goTab('jobs', 'new')),
        Kpi(Ic.hammer, '${js['prog']!.length}', context.t('inProgJ'), tone: 'navy', onTap: () => ShellScope.of(context).goTab('jobs', 'prog')),
        Kpi(Ic.circleCheck, '${js['done']!.length}', context.t('doneJ'), tone: 'ok', onTap: () => ShellScope.of(context).goTab('jobs', 'done')),
      ]),
      Sect(context.t('todayJobs'), action: context.t('viewAll'), onAction: () => ShellScope.of(context).goTab('jobs')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: today.isEmpty
            ? Box(pad: const EdgeInsets.all(20), child: Text(context.t('noJobsToday'), textAlign: TextAlign.center, style: ts(14, c: p.ink2)))
            : Column(children: [for (final r in today) JobCard(r)]),
      ),
      const SampleNote(),
    ]);
  }
}

class JobCard extends StatelessWidget {
  final Req r;
  const JobCard(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: () => openReq(context, r),
        pad: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Ic.clock, size: 15, color: p.accent),
            const SizedBox(width: 6),
            Expanded(child: Text(fmtWhen(r.scheduled, s.lang), style: ts(13.5, w: FontWeight.w600, c: p.accent))),
            StatusChip(r.status),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            PhotoThumb(r.photos.isEmpty ? 'asset:ceil' : r.photos.first, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.L(r.title), style: ts(15, w: FontWeight.w600, h: 1.35)),
                Text('${placeOf(context, r)} · ${context.L(rooms[r.room]!.$2)}', style: ts(12.5, c: p.ink3)),
              ]),
            ),
          ]),
          Divider(height: 24, color: p.line2),
          Row(children: [Icon(Ic.mapPin, size: 14, color: p.ink2), const SizedBox(width: 6), Expanded(child: Text(context.L(s.props[r.propId]!.address), style: ts(12.5, c: p.ink2)))]),
        ]),
      ),
    );
  }
}

class TechJobs extends StatefulWidget {
  final String? filter;
  const TechJobs({super.key, this.filter});
  @override
  State<TechJobs> createState() => _TechJobsState();
}

class _TechJobsState extends State<TechJobs> {
  late String f = widget.filter ?? 'new';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final js = jobSets(s.myJobs);
    final list = js[f]!;
    return TabPage([
      PageTitle(context.t('jobs2'), sub: s.user!.skill == null ? null : context.L(s.user!.skill!)),
      const SizedBox(height: 16),
      FilterTabs(items: [('new', context.t('pendingJ'), js['new']!.length), ('prog', context.t('inProgJ'), js['prog']!.length), ('done', context.t('doneJ'), js['done']!.length)], value: f, onChanged: (v) => setState(() => f = v)),
      const SizedBox(height: 14),
      Loaded('m-jobs', builder: (_) => list.isEmpty
          ? StateView('empty', context.t('noJobs'), context.t('noJobsD'))
          : Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [for (final r in list) f == 'done' ? ReqTile(r) : JobCard(r)]))),
    ]);
  }
}

class JobDetail extends StatefulWidget {
  final int id;
  const JobDetail(this.id, {super.key});
  @override
  State<JobDetail> createState() => _JobDetailState();
}

class _JobDetailState extends State<JobDetail> {
  final labor = TextEditingController();
  final notes = TextEditingController();
  bool showErr = false;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    final r = context.storeR.req(widget.id);
    if (r != null) {
      labor.text = r.labor > 0 ? fmtNum(r.labor) : '';
      notes.text = r.notes.of(context.storeR.lang);
    }
    _init = true;
  }

  static const tsteps = ['assigned', 'accepted', 'progress', 'review'];

  Future<void> _addPhotos(Req r, String kind) async {
    final s = context.storeR;
    final list = kind == 'before' ? r.before : r.after;
    final got = await pickPhotos(context, max: 3 - list.length);
    if (got.isEmpty) return;
    list.addAll(got);
    await s.update(r);
    if (mounted) toast(context, s.t('photoToast'), icon: Ic.image);
  }

  Future<void> _addMaterial(Req r) async {
    final s = context.storeR;
    final n = TextEditingController(), q = TextEditingController(text: '1'), pr = TextEditingController();
    Bi? preset;
    bool err = false;
    final ok = await sheet<bool>(context, (c) => StatefulBuilder(builder: (c, set) {
          int? parse(TextEditingController x) => int.tryParse(x.text.replaceAll(RegExp(r'[^0-9]'), ''));
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('addMaterial'), style: ts(19, w: FontWeight.w700)),
            Text('TR-${r.id}', style: numStyle.copyWith(fontSize: 13, color: c.pal.ink3)),
            const SizedBox(height: 16),
            Field(s.t('matName'), n, hint: s.lang == 'ar' ? 'مثال: صمام زاوية ½ إنش' : 'e.g. ½″ angle valve', error: err && n.text.trim().isEmpty ? s.t('matName') : null, onChanged: (_) => preset = null),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field(s.t('qty'), q, number: true, error: err && (parse(q) ?? 0) <= 0 ? '!' : null)),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: Field(s.t('price'), pr, number: true, suffixText: s.t('iqd'), error: err && (parse(pr) ?? 0) <= 0 ? s.t('price') : null)),
            ]),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (ar, en, price) in const [('صمام زاوية ½ إنش', '½″ angle valve', 3500), ('سيليكون مانع للتسرب', 'Sealant silicone', 4000), ('مصيدة بلاستيكية للمغسلة', 'Plastic sink trap', 6500)])
                PillChoice(s.lang == 'ar' ? ar : en, on: false, onTap: () => set(() {
                      preset = Bi(ar, en);
                      n.text = s.lang == 'ar' ? ar : en;
                      pr.text = '$price';
                    })),
            ]),
            const SizedBox(height: 18),
            Btn(s.t('addMaterial'), icon: Ic.plus, expand: true, onTap: () async {
              final qq = parse(q) ?? 0, pp = parse(pr) ?? 0;
              if (n.text.trim().isEmpty || qq <= 0 || pp <= 0) {
                set(() => err = true);
                return;
              }
              r.mats.add(MaterialItem(preset ?? Bi.same(n.text.trim()), qq, pp));
              await s.update(r);
              if (c.mounted) Navigator.pop(c, true);
            }),
          ]);
        }));
    if (ok == true && mounted) toast(context, s.t('savedToast'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final r = s.req(widget.id);
    if (r == null) return Scaffold(appBar: const TopBar(''), body: StateView('empty', context.t('noJobs'), ''));
    final tenant = s.person(r.tenantId);
    final prop = s.props[r.propId]!;
    final work = r.status == 'progress';
    final lock = ['review', 'completed'].contains(r.status);
    final si = tsteps.indexOf(r.status == 'completed' ? 'review' : r.status);
    final errAfter = showErr && r.after.isEmpty;
    final errLabor = showErr && r.labor <= 0;

    List<Widget>? actions;
    if (r.status == 'assigned') {
      actions = [
        Expanded(
          child: Btn(context.t('decline'), kind: BtnKind.ghost, onTap: () async {
            if (await confirm(context, s.t('declineQ'), s.t('declineD'), s.t('decline'))) {
              await s.decline(r);
              if (context.mounted) {
                toast(context, s.t('declinedToast'), icon: Ic.undoTwo);
                Navigator.pop(context);
              }
            }
          }),
        ),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: Btn(context.t('accept'), icon: Ic.check, onTap: () async {
          await s.accept(r);
          if (context.mounted) toast(context, s.t('acceptedToast'));
        })),
      ];
    } else if (r.status == 'accepted') {
      actions = [
        Expanded(child: Btn(context.t('startWork'), icon: Ic.play, onTap: () async {
          await s.start(r);
          if (context.mounted) toast(context, s.t('startedToast'));
        })),
      ];
    } else if (work) {
      actions = [
        Expanded(
          child: Btn(context.t('markDone'), icon: Ic.send, kind: BtnKind.blue, onTap: () async {
            if (r.after.isEmpty || r.labor <= 0) {
              setState(() => showErr = true);
              toast(context, s.t('completeReq'), icon: Ic.circleAlert);
              return;
            }
            final nt = notes.text.trim();
            if (nt.isNotEmpty) r.notes = Bi.same(nt);
            await s.finish(r);
            if (context.mounted) toast(context, s.t('doneToast'));
          }),
        ),
      ];
    }

    Widget photoRow(String kind, List<String> list) => SizedBox(
          height: 100,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: SizedBox(
                  width: 100,
                  child: Stack(fit: StackFit.expand, children: [
                    ClipRRect(borderRadius: BorderRadius.circular(14), child: Photo(list[i])),
                    PositionedDirectional(bottom: 6, start: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xB30A1633), borderRadius: BorderRadius.circular(99)), child: Text(context.t(kind), style: ts(10.5, w: FontWeight.w600, c: Colors.white)))),
                    if (!lock)
                      PositionedDirectional(top: 6, end: 6, child: GestureDetector(onTap: () async {
                        list.removeAt(i);
                        await s.update(r);
                      }, child: Container(width: 24, height: 24, decoration: const BoxDecoration(color: Color(0xB30A1633), shape: BoxShape.circle), child: const Icon(Ic.x, size: 13, color: Colors.white)))),
                  ]),
                ),
              ),
            if (!lock && list.length < 3)
              InkWell(
                onTap: () => _addPhotos(r, kind),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 100,
                  decoration: BoxDecoration(color: p.accentBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: kind == 'after' && errAfter ? Brand.bad : Brand.sky300, width: 1.5)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Ic.camera, color: p.accent),
                    const SizedBox(height: 6),
                    Text(context.t(kind == 'before' ? 'addBefore' : 'addAfter'), textAlign: TextAlign.center, style: ts(11.5, w: FontWeight.w500, c: p.accent)),
                  ]),
                ),
              ),
          ]),
        );

    return Scaffold(
      appBar: TopBar('TR-${r.id}'),
      bottomNavigationBar: actions == null ? null : ActionBar(actions),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (r.urgency == 'urgent') const UrgentTag(),
              Text('${context.L(cats[r.cat]!.name)} · ${context.L(rooms[r.room]!.$2)}', style: ts(12.5, c: p.ink3)),
            ]),
            const SizedBox(height: 6),
            Text(context.L(r.title), style: ts(22, w: FontWeight.w700, h: 1.3, ls: -.4)),
            const SizedBox(height: 14),
            Box(
              pad: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [Expanded(child: Text(context.t('updStatus'), style: ts(14, w: FontWeight.w600))), StatusChip(r.status)]),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < tsteps.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          AnimatedContainer(duration: const Duration(milliseconds: 400), height: 6, decoration: BoxDecoration(color: i <= si ? p.accent : p.line, borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 6),
                          Text(context.t('st_${tsteps[i]}'), style: ts(11, w: i == si ? FontWeight.w600 : FontWeight.w400, c: i <= si ? p.ink : p.ink3)),
                        ]),
                      ),
                    ),
                ]),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Group([
          RowTile(lead: const IconTile(Ic.calendarClock, tone: 'blue'), body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('scheduled'), style: ts(12.5, c: p.ink3)), Text(fmtWhen(r.scheduled, s.lang), style: ts(14, w: FontWeight.w600))])),
          RowTile(lead: const IconTile(Ic.mapPin), body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(placeOf(context, r), style: ts(12.5, c: p.ink3)), Text(context.L(prop.address), style: ts(14, w: FontWeight.w600))])),
          RowTile(lead: Avatar(tenant, size: 36), body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('tenantL'), style: ts(12.5, c: p.ink3)), Text(context.L(tenant.name), style: ts(14, w: FontWeight.w600))]), trailing: CallButton(tenant.phone)),
        ]),
        Sect(context.t('tenantPhotos'), trailing: Text('${r.photos.length}', style: numStyle.copyWith(fontSize: 12.5, color: p.ink3))),
        Gallery(r.photos),
        Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: NoteBox(Ic.messageSquareQuote, Text(context.L(r.desc).isEmpty ? '—' : context.L(r.desc)))),
        if (r.estimate > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: NoteBox(Ic.wallet, Text('${context.t('budget')}: ${fmtNum(r.estimate)} ${context.t('iqd')}'), kind: 'neutral'),
          ),
        if (work || lock) ...[
          Sect(context.t('beforeAfter')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              photoRow('before', r.before),
              const SizedBox(height: 10),
              photoRow('after', r.after),
              if (errAfter) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [const Icon(Ic.circleAlert, size: 14, color: Brand.bad), const SizedBox(width: 6), Text(context.t('needAfter'), style: ts(12.5, c: Brand.bad))])),
            ]),
          ),
          Sect(context.t('costs')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Box(
              pad: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Field(context.t('recordLabor'), labor, number: true, enabled: !lock, hint: '0', suffixText: context.t('iqd'), error: errLabor ? context.t('needLabor') : null, onChanged: (v) {
                  final n = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                  final f = n == 0 ? '' : fmtNum(n);
                  if (f != v) labor.value = TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
                  r.labor = n;
                  s.update(r);
                }),
                Text(context.t('materials'), style: ts(13, w: FontWeight.w500, c: p.ink2)),
                for (var i = 0; i < r.mats.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
                    child: Row(children: [
                      const IconTile(Ic.package),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(context.L(r.mats[i].name), style: ts(14, w: FontWeight.w500)),
                          Text('${r.mats[i].qty} × ${fmtNum(r.mats[i].price)}', style: numStyle.copyWith(fontSize: 12.5, color: p.ink3)),
                        ]),
                      ),
                      Money(r.mats[i].total),
                      if (!lock)
                        IconButton(
                          tooltip: 'remove',
                          onPressed: () async {
                            r.mats.removeAt(i);
                            await s.update(r);
                          },
                          icon: Icon(Ic.trashTwo, size: 18, color: p.ink3),
                        ),
                    ]),
                  ),
                if (!lock) ...[const SizedBox(height: 12), Btn(context.t('addMaterial'), icon: Ic.plus, kind: BtnKind.ghost, small: true, expand: true, onTap: () => _addMaterial(r))],
                const SizedBox(height: 14),
                Row(children: [Expanded(child: Text(context.t('total'), style: ts(16, w: FontWeight.w700))), Money(r.total, size: 16, w: FontWeight.w700)]),
              ]),
            ),
          ),
          Sect(context.t('notes')),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Field('', notes, lines: 4, enabled: !lock, hint: context.t('notesPh'))),
          if (lock)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: NoteBox(r.status == 'completed' ? Ic.circleCheck : Ic.hourglass, Text(context.t(r.status == 'completed' ? 'ownerClosed' : 'waitOwner')), kind: r.status == 'completed' ? 'ok' : 'info'),
            ),
        ] else ...[
          Sect(context.t('timeline')),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Box(pad: const EdgeInsets.all(18), child: TimelineView(r))),
        ],
      ]),
    );
  }
}
