import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../shell.dart';
import '../widgets.dart';
import 'common.dart';

List<String> lastMonthLabels(int n, String lang) {
  final now = DateTime.now();
  return List.generate(n, (i) => monthName(DateTime(now.year, now.month - (n - 1 - i), 1).month, lang));
}

class OwnerHome extends StatelessWidget {
  const OwnerHome({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final sp = s.monthlySpend(6);
    final labels = lastMonthLabels(6, s.lang);
    final pend = s.reqs.where((r) => r.status == 'pending').toList();
    final rev = s.reqs.where((r) => r.status == 'review').toList();
    final act = s.reqs.where((r) => r.isActive).length;
    final units = s.props.values.fold<int>(0, (a, x) => a + x.units);
    final occ = s.props.values.fold<int>(0, (a, x) => a + x.occupied);
    final mx = sp.fold<int>(1, (a, b) => a > b ? a : b);
    return TabPage([
      const GreetHeader(),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.t('monthMtd'), style: ts(13, c: Colors.white.withOpacity(.85))),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(text: fmtNum(sp.last), style: numStyle.copyWith(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1)),
              TextSpan(text: '  ${context.t('iqd')}', style: ts(16, w: FontWeight.w600, c: Colors.white.withOpacity(.85))),
            ]), style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Ic.calendar, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Expanded(child: Text('${context.t('mtd')} · ${rev.length} ${context.t('awaitCost')}', style: ts(13, c: Colors.white.withOpacity(.92)))),
            ]),
            const SizedBox(height: 18),
            Glass(
              pad: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: SizedBox(
                height: 58,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Container(width: 22, height: 4 + 30 * sp[i] / mx, decoration: BoxDecoration(color: Colors.white.withOpacity(i == 5 ? 1 : .45), borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 4),
                        Text(labels[i], maxLines: 1, style: ts(10, c: Colors.white.withOpacity(.85))),
                      ]),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      KpiGrid([
        Kpi(Ic.buildingTwo, '${s.props.length}', '${context.t('totalProps')} · $units ${context.t('units')}', onTap: () => ShellScope.of(context).goTab('props')),
        Kpi(Ic.wrench, '$act', context.t('activeR'), tone: 'navy', onTap: () => ShellScope.of(context).goTab('requests', 'prog')),
        Kpi(Ic.hourglass, '${pend.length + rev.length}', context.t('pendingA'), tone: 'warn', onTap: () => ShellScope.of(context).goTab('requests', 'pend')),
        Kpi(Ic.house, '${(occ * 100 / units).round()}%', '${context.t('occupancy')} · $occ/$units', tone: 'ok'),
      ]),
      Sect(context.t('needsYou'), action: context.t('viewAll'), onAction: () => ShellScope.of(context).goTab('requests', 'pend')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: rev.isEmpty && pend.isEmpty
            ? Box(pad: const EdgeInsets.all(20), child: Text(context.t('nothingWaiting'), textAlign: TextAlign.center, style: ts(14, c: p.ink2)))
            : Column(children: [for (final r in [...rev, ...pend]) ReqTile(r, showTenant: true)]),
      ),
      Sect(context.t('analytics'), action: context.t('viewAll'), onAction: () => ShellScope.of(context).goTab('analytics')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Box(
          pad: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [Expanded(child: Text(context.t('spend'), style: ts(14, w: FontWeight.w600))), Text(context.t('sixMonths'), style: ts(12, c: p.ink3))]),
            const SizedBox(height: 10),
            BarChart(values: sp, labels: labels, highlight: sp.indexOf(sp.reduce((a, b) => a > b ? a : b))),
          ]),
        ),
      ),
      Sect(context.t('recent')),
      if (s.notes.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(context.t('emptyNT'), style: ts(14, c: p.ink2)))
      else
        Group([
          for (final n in s.notes.take(4))
            RowTile(
              onTap: () {
                s.markRead(n);
                final r = n.reqId == null ? null : s.req(n.reqId!);
                if (r != null) openReq(context, r);
              },
              lead: IconTile(noteIcons[n.icon] ?? Ic.bell, tone: n.kind),
              body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.L(n.title), style: ts(13.5, w: FontWeight.w600)),
                Text('${context.L(n.body)} · ${ago(n.at, s.lang)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, c: p.ink3)),
              ]),
            ),
        ]),
      const SampleNote(),
    ]);
  }
}

class OwnerInbox extends StatefulWidget {
  final String? filter;
  const OwnerInbox({super.key, this.filter});
  @override
  State<OwnerInbox> createState() => _OwnerInboxState();
}

class _OwnerInboxState extends State<OwnerInbox> {
  late String f = widget.filter ?? 'pend';
  String prop = 'all';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final sets = {
      'pend': s.reqs.where((r) => ['pending', 'review'].contains(r.status)).toList(),
      'prog': s.reqs.where((r) => ['approved', 'assigned', 'accepted', 'progress'].contains(r.status)).toList(),
      'hist': s.reqs.where((r) => !r.isActive).toList(),
    };
    final list = sets[f]!.where((r) => prop == 'all' || r.propId == prop).toList();
    return TabPage([
      PageTitle(context.t('inbox'), sub: context.t('allProps')),
      const SizedBox(height: 16),
      FilterTabs(items: [('pend', context.t('pendingTab'), sets['pend']!.length), ('prog', context.t('inProgTab'), sets['prog']!.length), ('hist', context.t('historyTab'), sets['hist']!.length)], value: f, onChanged: (v) => setState(() => f = v)),
      const SizedBox(height: 8),
      FilterTabs(pills: true, items: [('all', context.t('all'), null), for (final x in s.props.values) (x.id, context.L(x.name), null)], value: prop, onChanged: (v) => setState(() => prop = v)),
      const SizedBox(height: 14),
      Loaded('o-inbox', builder: (_) => list.isEmpty
          ? StateView('empty', context.t('emptyT'), context.t('noReqView'))
          : Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [for (final r in list) ReqTile(r, showTenant: true)]))),
    ]);
  }
}

class PropertiesScreen extends StatefulWidget {
  final String? view;
  const PropertiesScreen({super.key, this.view});
  @override
  State<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends State<PropertiesScreen> {
  late String v = widget.view ?? 'props';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final units = s.props.values.fold<int>(0, (a, x) => a + x.units);
    return TabPage([
      PageTitle(v == 'props' ? context.t('props') : context.t('tenants'), sub: '${s.props.length} ${context.t('props')} · $units ${context.t('units')}'),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
        child: Seg(items: [('props', context.t('props'), Ic.buildingTwo), ('tenants', context.t('tenants'), Ic.users)], value: v, onChanged: (x) => setState(() => v = x)),
      ),
      Loaded('o-props', builder: (_) => v == 'props'
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                for (final x in s.props.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Box(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PropertyDetail(x.id))),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          SizedBox(
                            height: 120,
                            child: Stack(fit: StackFit.expand, children: [
                              Photo('asset:${x.photo}'),
                              PositionedDirectional(
                                top: 12, start: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(.92), borderRadius: BorderRadius.circular(99)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Ic.mapPin, size: 13, color: Brand.navy), const SizedBox(width: 4), Text(context.L(x.city), style: ts(12, w: FontWeight.w600, c: Brand.navy))]),
                                ),
                              ),
                            ]),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(children: [
                                Expanded(child: Text(context.L(x.name), style: ts(16, w: FontWeight.w600))),
                                if (s.reqs.any((r) => r.propId == x.id && r.isActive))
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: p.warnBg, borderRadius: BorderRadius.circular(99)),
                                    child: Text('${s.reqs.where((r) => r.propId == x.id && r.isActive).length} ${context.t('active')}', style: ts(12, w: FontWeight.w600, c: Brand.warn)),
                                  ),
                              ]),
                              Text(context.L(x.address), style: ts(12.5, c: p.ink3)),
                              const SizedBox(height: 12),
                              HBar(label: context.t('occupancy'), value: '${x.occupied}/${x.units}', frac: x.occupied / x.units),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            )
          : Column(children: [
              for (final x in s.props.values) ...[
                Sect(context.L(x.name), trailing: Text(context.L(x.city), style: ts(12, c: p.ink3))),
                Group([for (final u in s.tenantsOf(x.id)) TenantRow(u)]),
              ],
            ])),
    ]);
  }
}

class TenantRow extends StatelessWidget {
  final AppUser u;
  const TenantRow(this.u, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final n = s.reqs.where((r) => r.tenantId == u.id).length;
    return RowTile(
      lead: Avatar(u),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.L(u.name), style: ts(14, w: FontWeight.w600)),
        Text('${context.t('unit')} ${u.unit} · ${context.t('leaseEnd')} ${u.lease ?? '—'} · $n ${context.t('reqs')}', style: ts(12.5, c: context.pal.ink3)),
      ]),
      trailing: CallButton(u.phone),
    );
  }
}

class PropertyDetail extends StatelessWidget {
  final String id;
  const PropertyDetail(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final x = s.props[id]!;
    final rs = s.reqs.where((r) => r.propId == id).toList();
    Widget meta(String k, Widget v) => Container(
          color: p.surface,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: ts(12, c: p.ink3)), v]),
        );
    final bold = ts(14, w: FontWeight.w600);
    return Scaffold(
      appBar: TopBar(context.L(x.name)),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(borderRadius: BorderRadius.circular(24), child: SizedBox(height: 180, child: Photo('asset:${x.photo}'))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.L(x.name), style: ts(22, w: FontWeight.w700, ls: -.4)),
            Row(children: [Icon(Ic.mapPin, size: 15, color: p.ink2), const SizedBox(width: 6), Expanded(child: Text(context.L(x.address), style: ts(14, c: p.ink2)))]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              color: p.line2,
              child: Column(children: [
                Row(children: [
                  Expanded(child: meta(context.t('unitsCap'), Text('${x.units}', style: bold))),
                  const SizedBox(width: 1),
                  Expanded(child: meta(context.t('occupancy'), Text('${(x.occupied * 100 / x.units).round()}%', style: bold))),
                ]),
                const SizedBox(height: 1),
                Row(children: [
                  Expanded(child: meta(context.t('requestsYr'), Text('${rs.length}', style: bold))),
                  const SizedBox(width: 1),
                  Expanded(child: meta(context.t('spendYr'), Money(s.spendYear(id)))),
                ]),
              ]),
            ),
          ),
        ),
        Sect(context.t('tenants'), trailing: Text.rich(TextSpan(children: [TextSpan(text: '${context.t('monthlyRent')}: '), TextSpan(text: fmtNum(x.rent), style: numStyle)]), style: ts(12, c: p.ink3))),
        Group([for (final u in s.tenantsOf(id)) TenantRow(u)]),
        Sect(context.t('history')),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [for (final r in rs) ReqTile(r, showTenant: true)])),
      ]),
    );
  }
}

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int range = 6;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final vals = s.monthlySpend(range);
    final labels = lastMonthLabels(range, s.lang).map((l) => range == 12 ? (s.lang == 'ar' ? l.substring(0, l.length > 3 ? 3 : l.length) : l.substring(0, 1)) : l).toList();
    final total = vals.fold<int>(0, (a, b) => a + b);
    final byCat = s.spendBy((e) => e.cat, months: range).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final byProp = s.spendBy((e) => e.propId, months: range).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final closed = s.reqs.where((r) => r.status == 'completed').toList();
    final avgCost = closed.isEmpty ? 0 : closed.fold<int>(0, (a, r) => a + r.total) ~/ closed.length;
    final avgDays = closed.isEmpty ? 0.0 : closed.fold<double>(0, (a, r) => a + (r.done ?? r.created).difference(r.created).inHours / 24) / closed.length;
    final techs = s.techs..sort((a, b) => b.rating.compareTo(a.rating));
    final hi = vals.indexOf(vals.reduce((a, b) => a > b ? a : b));
    return TabPage([
      PageTitle(context.t('expenses'), sub: '${context.t('year')} ${DateTime.now().year}'),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Box(
          pad: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.t('lastMonths').replaceAll('{n}', '$range'), style: ts(12.5, c: p.ink3)),
                  Money(total, size: 26, w: FontWeight.w700),
                ]),
              ),
              SizedBox(width: 136, child: Seg(items: const [('6', '6', null), ('12', '12', null)], value: '$range', onChanged: (v) => setState(() => range = int.parse(v)))),
            ]),
            const SizedBox(height: 14),
            BarChart(values: vals, labels: labels, highlight: hi),
            const SizedBox(height: 12),
            Text(context.t('peak'), style: ts(12.5, c: p.ink2)),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      KpiGrid([
        Kpi(Ic.receipt, fmtNum(avgCost), '${context.t('avgCost')} · ${context.t('iqd')}'),
        Kpi(Ic.timer, avgDays.toStringAsFixed(1), '${context.t('avgTime')} · ${context.t('days')}', tone: 'ok'),
      ]),
      Sect(context.t('byCat')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Box(
          pad: const EdgeInsets.fromLTRB(18, 18, 18, 4),
          child: Column(children: [
            for (var i = 0; i < byCat.length; i++)
              HBar(
                icon: cats[byCat[i].key]?.icon,
                label: cats[byCat[i].key] == null ? byCat[i].key : context.L(cats[byCat[i].key]!.name),
                value: '${fmtNum(byCat[i].value)} · ${total == 0 ? 0 : (byCat[i].value * 100 / total).round()}%',
                frac: byCat[i].value / byCat.first.value,
                color: p.accent.withOpacity(1 - i * .12),
              ),
          ]),
        ),
      ),
      Sect(context.t('byProp')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Box(
          pad: const EdgeInsets.fromLTRB(18, 18, 18, 4),
          child: Column(children: [
            for (final e in byProp)
              HBar(label: context.L(s.props[e.key]!.name), value: '${total == 0 ? 0 : (e.value * 100 / total).round()}%', frac: total == 0 ? 0.0 : e.value / total, color: Brand.sky400),
          ]),
        ),
      ),
      Sect(context.t('techPerf')),
      Group([
        for (final m in techs)
          RowTile(
            lead: Avatar(m, size: 34),
            body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.L(m.name), style: ts(13.5, w: FontWeight.w600)),
              Text('${m.skill == null ? '' : context.L(m.skill!)} · ${m.jobs + s.reqs.where((r) => r.techId == m.id && r.status == 'completed').length} ${context.t('jobsDone')}', style: ts(12, c: p.ink3)),
            ]),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Ic.star, size: 14, color: Color(0xFFF2A93B)), const SizedBox(width: 3), Text('${m.rating}', style: numStyle.copyWith(fontSize: 13, color: Brand.warn))]),
          ),
      ]),
      const SampleNote(),
    ]);
  }
}
