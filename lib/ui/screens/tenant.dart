import 'package:flutter/material.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../shell.dart';
import '../widgets.dart';
import 'common.dart';
import 'detail.dart';

void openNewRequest(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const NewRequestFlow()));

class TenantHome extends StatelessWidget {
  const TenantHome({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final u = s.user!;
    final mine = s.myRequests;
    final act = mine.where((r) => r.isActive).toList();
    final done = mine.where((r) => r.status == 'completed').length;
    final prop = s.props[u.propId];
    return TabPage([
      const GreetHeader(),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Ic.mapPin, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Expanded(child: Text(prop == null ? '' : '${context.L(prop.name)} · ${context.t('unit')} ${u.unit}', style: ts(13, c: Colors.white.withOpacity(.88)))),
            ]),
            const SizedBox(height: 14),
            Text(context.t('somethingFix'), style: ts(24, w: FontWeight.w700, c: Colors.white, h: 1.25, ls: -.4)),
            const SizedBox(height: 6),
            Text(context.t('reportD'), style: ts(14, c: Colors.white.withOpacity(.85))),
            const SizedBox(height: 20),
            Btn(context.t('reportIssue'), icon: Ic.camera, kind: BtnKind.white, onTap: () async => openNewRequest(context)),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      KpiGrid([
        Kpi(Ic.loader, '${act.length}', context.t('activeReqs'), onTap: () => ShellScope.of(context).goTab('requests', 'active')),
        Kpi(Ic.circleCheck, '$done', context.t('repairsDone'), tone: 'ok', onTap: () => ShellScope.of(context).goTab('requests', 'completed')),
      ]),
      Sect(context.t('activeReqs'), action: context.t('viewAll'), onAction: () => ShellScope.of(context).goTab('requests', 'active')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: act.isEmpty
            ? Box(pad: const EdgeInsets.all(20), child: Text(context.t('emptyT'), textAlign: TextAlign.center, style: ts(14, c: context.pal.ink2)))
            : Column(children: [for (final r in act) ReqTile(r)]),
      ),
      if (s.notes.isNotEmpty) ...[
        Sect(context.t('latest')),
        Group([
          for (final n in s.notes.take(3))
            RowTile(
              onTap: () {
                s.markRead(n);
                final r = n.reqId == null ? null : s.req(n.reqId!);
                if (r != null) openReq(context, r);
              },
              lead: IconTile(noteIcons[n.icon] ?? Ic.bell, tone: 'blue'),
              body: Text(context.L(n.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13.5, w: FontWeight.w600)),
              trailing: Icon(Ic.chevronRight, size: 18, color: context.pal.ink3),
            ),
        ]),
      ],
      const SampleNote(),
    ]);
  }
}

class TenantRequests extends StatefulWidget {
  final String? filter;
  const TenantRequests({super.key, this.filter});
  @override
  State<TenantRequests> createState() => _TenantRequestsState();
}

class _TenantRequestsState extends State<TenantRequests> {
  late String f = widget.filter ?? 'active';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final u = s.user!;
    final mine = s.myRequests;
    final sets = {'active': mine.where((r) => r.isActive).toList(), 'completed': mine.where((r) => !r.isActive).toList(), 'all': mine};
    final list = sets[f]!;
    return TabPage([
      PageTitle(context.t('myReqs'), sub: u.propId == null ? null : '${context.L(s.props[u.propId]!.name)} · ${context.t('unit')} ${u.unit}'),
      const SizedBox(height: 16),
      FilterTabs(items: [for (final k in ['active', 'completed', 'all']) (k, context.t(k), sets[k]!.length)], value: f, onChanged: (v) => setState(() => f = v)),
      const SizedBox(height: 14),
      Loaded('t-reqs', builder: (_) => list.isEmpty
          ? StateView('empty', context.t('emptyT'), context.t('emptyD'), action: Btn(context.t('reportIssue'), icon: Ic.plus, small: true, onTap: () async => openNewRequest(context)))
          : Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [for (final r in list) ReqTile(r)]))),
    ]);
  }
}

// ---------- new request ----------
class NewRequestFlow extends StatefulWidget {
  const NewRequestFlow({super.key});
  @override
  State<NewRequestFlow> createState() => _NewRequestFlowState();
}

class _NewRequestFlowState extends State<NewRequestFlow> {
  int step = 1;
  String? room, cat;
  String urg = 'normal', access = 'afternoon';
  final photos = <String>[];
  final title = TextEditingController(), desc = TextEditingController();
  bool titleErr = false;

  bool get ok => switch (step) { 1 => room != null, 2 => cat != null, 4 => title.text.trim().length >= 4, _ => true };

  Future<void> addPhotos() async {
    if (photos.length >= 6) {
      toast(context, context.storeR.t('maxPhotos'), icon: Ic.circleAlert);
      return;
    }
    final got = await pickPhotos(context, max: 6 - photos.length);
    if (got.isNotEmpty && mounted) {
      setState(() => photos.addAll(got));
      toast(context, context.storeR.t('photoToast'), icon: Ic.image);
    }
  }

  Future<void> submit() async {
    final s = context.storeR;
    final nav = Navigator.of(context);
    await Future.delayed(const Duration(milliseconds: 500));
    final id = await s.submitRequest(room: room!, cat: cat!, urgency: urg, access: access, title: title.text, desc: desc.text,
        photos: photos.isEmpty ? ['asset:ceil'] : List.of(photos));
    nav.pushReplacement(MaterialPageRoute(builder: (_) => SentScreen(id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final u = s.user!;
    final prop = s.props[u.propId]!;
    const heads = [('', ''), ('s1', 's1d'), ('s2', 's2d'), ('s3', 's3d'), ('s4', 's4d'), ('s5', 's5d')];
    Widget body;
    switch (step) {
      case 1:
        body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Box(
            color: p.accentBg,
            border: Border.all(color: p.accent, width: 1.5),
            pad: const EdgeInsets.all(12),
            child: Row(children: [
              PhotoThumb('asset:${prop.photo}', size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.L(prop.name), style: ts(14.5, w: FontWeight.w600)),
                  Text('${context.t('unit')} ${u.unit} · ${context.L(prop.address)}', style: ts(12.5, c: p.ink2)),
                ]),
              ),
              Container(width: 24, height: 24, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle), child: const Icon(Ic.check, size: 14, color: Colors.white)),
            ]),
          ),
          const SizedBox(height: 22),
          Text(context.t('room'), style: ts(14, w: FontWeight.w600)),
          const SizedBox(height: 10),
          _grid([
            for (final e in rooms.entries) Choice(icon: e.value.$1, title: context.L(e.value.$2), on: room == e.key, onTap: () => setState(() => room = e.key)),
          ]),
        ]);
      case 2:
        body = _grid([
          for (final e in cats.entries) Choice(icon: e.value.icon, title: context.L(e.value.name), sub: context.L(e.value.desc), on: cat == e.key, onTap: () => setState(() => cat = e.key)),
        ]);
      case 3:
        body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8,
            children: [
              InkWell(
                onTap: addPhotos,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(color: p.accentBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.sky300, width: 1.5)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Ic.camera, color: p.accent), const SizedBox(height: 6), Text(context.t('addPhoto'), style: ts(12, w: FontWeight.w500, c: p.accent))]),
                ),
              ),
              for (var i = 0; i < photos.length; i++)
                Stack(fit: StackFit.expand, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(14), child: Photo(photos[i])),
                  PositionedDirectional(
                    top: 6, end: 6,
                    child: GestureDetector(
                      onTap: () => setState(() => photos.removeAt(i)),
                      child: Container(width: 26, height: 26, decoration: const BoxDecoration(color: Color(0xB30A1633), shape: BoxShape.circle), child: const Icon(Ic.x, size: 14, color: Colors.white)),
                    ),
                  ),
                ]),
            ],
          ),
          const SizedBox(height: 16),
          NoteBox(Ic.lightbulb, Text(context.t('tipPhoto'))),
          if (photos.isEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(() => photos.add('asset:${const {'plumbing': 'pipe', 'electrical': 'socket', 'ac': 'ac', 'carpentry': 'door', 'painting': 'damp', 'appliances': 'heater'}[cat] ?? 'pipe'}')),
                child: Text(context.t('samplePhoto'), style: ts(13, w: FontWeight.w500, c: p.accent)),
              ),
            ),
        ]);
      case 4:
        body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Field(context.t('titleL'), title, hint: context.t('titlePh'), onChanged: (_) => setState(() {})),
          Field(context.t('descL'), desc, hint: context.t('descPh'), lines: 4),
          const SizedBox(height: 4),
          Text(context.t('urgency'), style: ts(13, w: FontWeight.w500, c: p.ink2)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in ['low', 'normal', 'urgent']) PillChoice(context.t('u_$x'), icon: x == 'urgent' ? Ic.flame : null, on: urg == x, onTap: () => setState(() => urg = x)),
          ]),
          const SizedBox(height: 18),
          Text(context.t('access'), style: ts(13, w: FontWeight.w500, c: p.ink2)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in ['morning', 'afternoon', 'evening']) PillChoice(context.t(x), on: access == x, onTap: () => setState(() => access = x)),
          ]),
        ]);
      default:
        Widget line(IconData i, String k, String v, int st) => RowTile(
              lead: IconTile(i),
              body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: ts(12.5, c: p.ink3)), Text(v, style: ts(14, w: FontWeight.w600))]),
              trailing: TextButton(onPressed: () => setState(() => step = st), child: Text(context.t('edit'), style: ts(13, c: p.accent))),
            );
        body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Box(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (photos.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Row(children: [for (final ph in photos.take(4)) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: PhotoThumb(ph, size: 64))]),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title.text.trim(), style: ts(17, w: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(desc.text.trim().isEmpty ? '—' : desc.text.trim(), style: ts(14, c: p.ink2, h: 1.6)),
                  ]),
                ),
                Divider(height: 1, color: p.line2),
                line(Ic.mapPin, context.t('location'), '${context.L(prop.name)} · ${context.t('unit')} ${u.unit} · ${context.L(rooms[room]!.$2)}', 1),
                line(Ic.tag, context.t('category'), context.L(cats[cat]!.name), 2),
                line(Ic.flame, context.t('urgency'), context.t('u_$urg'), 4),
                line(Ic.clock, context.t('access'), context.t(access), 4),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          NoteBox(Ic.bellRing, Text(context.t('notifyOwner'))),
        ]);
    }
    return PopScope(
      canPop: step == 1,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => step--);
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(82),
          child: Column(children: [
            TopBar(context.t('newReq'), leading: Ic.x, onLeading: () => Navigator.pop(context),
                trailing: SizedBox(width: 44, child: Text('$step/5', textAlign: TextAlign.end, style: numStyle.copyWith(color: p.ink3, fontSize: 13)))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                for (var i = 1; i <= 5; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 4, margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(color: i <= step ? p.accent : p.line, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: ListView(key: ValueKey(step), padding: const EdgeInsets.fromLTRB(20, 22, 20, 24), children: [
            Text(context.t(heads[step].$1), style: ts(24, w: FontWeight.w700, ls: -.4)),
            const SizedBox(height: 4),
            Text(context.t(heads[step].$2), style: ts(14, c: p.ink2)),
            const SizedBox(height: 20),
            body,
          ]),
        ),
        bottomNavigationBar: ActionBar([
          if (step > 1) ...[Expanded(child: Btn(context.t('back'), kind: BtnKind.ghost, onTap: () async => setState(() => step--))), const SizedBox(width: 10)],
          Expanded(
            flex: 2,
            child: Btn(step < 5 ? context.t('continue') : context.t('submit'), icon: step < 5 ? Ic.arrowRight : Ic.send, enabled: ok,
                onTap: step < 5 ? () async => setState(() => step++) : submit),
          ),
        ]),
      ),
    );
  }

  Widget _grid(List<Widget> items) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: items[i]),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < items.length ? items[i + 1] : const SizedBox()),
          ]),
        ),
      ));
    }
    return Column(children: rows);
  }
}

class SentScreen extends StatelessWidget {
  final int id;
  const SentScreen(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(children: [
                  StateView('success', context.t('sent'), context.t('sentD')),
                  Box(
                    pad: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    child: IntrinsicHeight(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('reqNo'), style: ts(12, c: p.ink3)), Text('TR-$id', style: numStyle.copyWith(fontWeight: FontWeight.w700, color: p.ink))]),
                        VerticalDivider(color: p.line, width: 36),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('status'), style: ts(12, c: p.ink3)), Text(context.t('st_pending'), style: ts(14, w: FontWeight.w600, c: Brand.warn))]),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(children: [
              Btn(context.t('track'), expand: true, onTap: () async => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => RequestDetail(id)))),
              const SizedBox(height: 10),
              Btn(context.t('backHome'), kind: BtnKind.ghost, expand: true, onTap: () async => Navigator.pop(context)),
            ]),
          ),
        ]),
      ),
    );
  }
}
