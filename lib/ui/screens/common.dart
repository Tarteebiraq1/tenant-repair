import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../shell.dart';
import '../widgets.dart';
import 'detail.dart';
import 'tech.dart';

void openReq(BuildContext context, Req r) {
  final s = context.storeR;
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => s.role == Role.tech ? JobDetail(r.id) : RequestDetail(r.id)));
}

String placeOf(BuildContext c, Req r) => '${c.L(c.store.props[r.propId]!.name)} · ${c.t('unit')} ${r.unit}';

class ReqTile extends StatelessWidget {
  final Req r;
  final bool showTenant;
  const ReqTile(this.r, {super.key, this.showTenant = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = context.store;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: () => openReq(context, r),
        pad: const EdgeInsets.all(14),
        child: Row(children: [
          PhotoThumb(r.photos.isEmpty ? 'asset:ceil' : r.photos.first),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.L(r.title), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, w: FontWeight.w600)),
              const SizedBox(height: 3),
              Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('TR-${r.id}', style: numStyle.copyWith(fontSize: 12, color: p.ink3)),
                Text('·', style: TextStyle(color: p.ink3)),
                Text(showTenant ? context.L(s.person(r.tenantId).name) : context.L(rooms[r.room]!.$2), style: ts(12.5, c: p.ink3)),
                if (r.urgency == 'urgent' && r.isActive) const UrgentTag(),
              ]),
              const SizedBox(height: 7),
              StatusChip(r.status),
            ]),
          ),
          Icon(Ic.chevronRight, size: 18, color: p.ink3),
        ]),
      ),
    );
  }
}

const steps = ['submitted', 'approved', 'assigned', 'accepted', 'progress', 'review', 'completed'];

class TimelineView extends StatelessWidget {
  final Req r;
  const TimelineView(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = context.store;
    Widget dot(String state) => Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state == 'done' ? p.accent : state == 'rej' ? Brand.bad : p.surface,
            border: Border.all(color: state == 'done' ? p.accent : state == 'rej' ? Brand.bad : state == 'cur' ? p.accent : p.line, width: 2),
            boxShadow: state == 'cur' ? [BoxShadow(color: p.accent.withOpacity(.18), spreadRadius: 5)] : null,
          ),
          child: state == 'done'
              ? const Icon(Ic.check, size: 14, color: Colors.white)
              : state == 'rej'
                  ? const Icon(Ic.x, size: 14, color: Colors.white)
                  : state == 'cur'
                      ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)))
                      : null,
        );
    Widget row(String state, String title, String? sub, bool last, bool lineDone) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              dot(state),
              if (!last) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2), decoration: BoxDecoration(color: lineDone ? p.accent : p.line, borderRadius: BorderRadius.circular(2)))),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(height: 28, child: Align(alignment: AlignmentDirectional.centerStart, child: Text(title, style: ts(14, w: state == 'todo' ? FontWeight.w500 : FontWeight.w600, c: state == 'todo' ? p.ink3 : p.ink)))),
                  if (sub != null) Text(sub, style: ts(12.5, c: p.ink3, h: 1.5)),
                ]),
              ),
            ),
          ]),
        );

    if (r.status == 'rejected') {
      return Column(children: [
        row('done', context.t('tl_submitted'), fmtDateTime(r.created), false, false),
        row('rej', context.t('tl_rejected'), '${fmtDateTime(r.at('rejected') ?? r.created)}\n${context.t(r.reason ?? 'rr4')}', true, false),
      ]);
    }
    final idx = steps.indexOf(r.status == 'pending' ? 'submitted' : r.status);
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        () {
          final st = steps[i];
          final state = i <= idx ? 'done' : i == idx + 1 ? 'cur' : 'todo';
          final at = st == 'submitted' ? r.created : r.at(st);
          String? sub = at != null && i <= idx ? fmtDateTime(at) : (state == 'cur' ? '${context.t('waiting')}…' : null);
          if (st == 'assigned' && r.techId != null && i <= idx) sub = '${context.L(s.person(r.techId!).name)}${at != null ? ' · ${fmtDateTime(at)}' : ''}';
          if (st == 'approved' && r.estimate > 0 && i <= idx) sub = '${context.t('estimate')}: ${fmtNum(r.estimate)} ${context.t('iqd')}';
          return row(state, context.t('tl_$st'), sub, i == steps.length - 1, i < idx);
        }(),
    ]);
  }
}

class CostCard extends StatelessWidget {
  final Req r;
  final bool ownerView;
  const CostCard(this.r, {super.key, this.ownerView = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final over = r.estimate > 0 && r.total > r.estimate;
    final pct = r.estimate > 0 ? ((r.total - r.estimate) / r.estimate * 100).round() : 0;
    Widget line(String l, int v, {String? q}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: l), if (q != null) TextSpan(text: '  × $q', style: numStyle.copyWith(color: p.ink3))]), style: ts(14, c: p.ink2))),
            Money(v),
          ]),
        );
    return Box(
      pad: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(r.status == 'completed' ? context.t('finalCost') : context.t('costs'), style: ts(16, w: FontWeight.w600))),
          if (r.estimate > 0) Text('${context.t('estimate')}: ${fmtNum(r.estimate)} ${context.t('iqd')}', style: ts(12, c: p.ink3)),
        ]),
        const SizedBox(height: 4),
        line(context.t('labor'), r.labor),
        for (final m in r.mats) line(context.L(m.name), m.total, q: '${m.qty}'),
        Divider(color: p.line, height: 18),
        Row(children: [Expanded(child: Text(context.t('total'), style: ts(16, w: FontWeight.w700))), Money(r.total, size: 16, w: FontWeight.w700)]),
        if (ownerView && r.status == 'review') ...[
          const SizedBox(height: 12),
          NoteBox(over ? Ic.triangleAlert : Ic.circleCheck, Text(over ? '${context.t('overEst')} $pct%' : context.t('withinEst')), kind: over ? 'warn' : 'ok'),
        ],
      ]),
    );
  }
}

class PersonCard extends StatelessWidget {
  final AppUser u;
  final String? extra;
  const PersonCard(this.u, {super.key, this.extra});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Box(
      pad: const EdgeInsets.all(16),
      child: Row(children: [
        Avatar(u),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.L(u.name), style: ts(14.5, w: FontWeight.w600)),
            Row(children: [
              if (u.skill != null) Flexible(child: Text(context.L(u.skill!), overflow: TextOverflow.ellipsis, style: ts(12.5, c: p.ink3))),
              if (u.rating > 0) ...[const SizedBox(width: 6), const Icon(Ic.star, size: 13, color: Color(0xFFF2A93B)), const SizedBox(width: 2), Text('${u.rating}', style: numStyle.copyWith(fontSize: 12.5, color: Brand.warn))],
            ]),
            if (extra != null) Padding(padding: const EdgeInsets.only(top: 2), child: Row(children: [Icon(Ic.clock, size: 13, color: p.accent), const SizedBox(width: 4), Text(extra!, style: ts(12.5, c: p.accent))])),
          ]),
        ),
        CallButton(u.phone),
      ]),
    );
  }
}

/// Shows the number (calls need the phone app; the number stays visible and copyable).
class CallButton extends StatelessWidget {
  final String phone;
  const CallButton(this.phone, {super.key});
  @override
  Widget build(BuildContext context) => CircleBtn(Ic.phone, size: 42, tip: phone, onTap: () {
        sheet(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(c.t('call'), style: ts(19, w: FontWeight.w700)),
              const SizedBox(height: 14),
              Box(
                pad: const EdgeInsets.all(18),
                child: Row(children: [
                  IconTile(Ic.phone, tone: 'blue'),
                  const SizedBox(width: 12),
                  Expanded(child: Directionality(textDirection: TextDirection.ltr, child: SelectableText('+964 ${phone.substring(1, 4)} ${phone.substring(4, 7)} ${phone.substring(7)}', style: numStyle.copyWith(fontSize: 18, fontWeight: FontWeight.w600, color: c.pal.ink)))),
                ]),
              ),
              const SizedBox(height: 16),
              Btn(c.t('done'), expand: true, onTap: () async => Navigator.pop(c)),
            ]));
      });
}

class GreetHeader extends StatelessWidget {
  const GreetHeader({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final h = DateTime.now().hour;
    final greet = context.ar ? (h < 12 ? 'صباح الخير' : 'مساء الخير') : (h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: Row(children: [
        GestureDetector(onTap: () => ShellScope.of(context).goTab('profile'), child: Avatar(s.user!)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greet, style: ts(13, c: context.pal.ink3)),
            Text(context.L(s.user!.name).split(' ').first, style: ts(19, w: FontWeight.w600, ls: -.2)),
          ]),
        ),
        CircleBtn(Ic.bell, dot: s.unread > 0, tip: context.t('notifications'), onTap: () {
          if (s.role == Role.owner) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(pushed: true)));
          } else {
            ShellScope.of(context).goTab('alerts');
          }
        }),
      ]),
    );
  }
}

/// Scrollable page body used by tab screens (leaves room for the floating tab bar).
class TabPage extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  const TabPage(this.children, {super.key, this.onRefresh});
  @override
  Widget build(BuildContext context) {
    final list = ListView(padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 120), children: children);
    return Scaffold(body: onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, color: context.pal.accent, child: list));
  }
}

class SampleNote extends StatelessWidget {
  const SampleNote({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Text(context.t('sample'), textAlign: TextAlign.center, style: ts(11.5, c: context.pal.ink3)),
      );
}

// ---------- notifications ----------
class NotificationsScreen extends StatelessWidget {
  final bool pushed;
  const NotificationsScreen({super.key, this.pushed = false});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final list = s.notes;
    final body = [
      if (!pushed) PageTitle(context.t('notifications')),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(children: [
          Expanded(child: Text('${s.unread} ${context.t('unread')}', style: ts(14, c: context.pal.ink2))),
          if (s.unread > 0) GestureDetector(onTap: s.markAllRead, child: Text(context.t('markRead'), style: ts(13, w: FontWeight.w500, c: context.pal.accent))),
        ]),
      ),
      Loaded('notes-${s.uid}', builder: (_) {
        if (list.isEmpty) return StateView('bell', context.t('emptyNT'), context.t('emptyND'));
        return Group([
          for (final n in list)
            RowTile(
              tinted: n.unread,
              onTap: () {
                s.markRead(n);
                final r = n.reqId == null ? null : s.req(n.reqId!);
                if (r != null) openReq(context, r);
              },
              lead: IconTile(noteIcons[n.icon] ?? Ic.bell, tone: n.kind),
              body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.L(n.title), style: ts(14, w: n.unread ? FontWeight.w600 : FontWeight.w500, h: 1.4)),
                Text(context.L(n.body), style: ts(12.5, c: context.pal.ink3)),
                const SizedBox(height: 3),
                Text(ago(n.at, s.lang), style: ts(12, c: context.pal.ink3)),
              ]),
              trailing: n.unread ? Container(width: 8, height: 8, decoration: BoxDecoration(color: context.pal.accent, shape: BoxShape.circle)) : null,
            ),
        ]);
      }),
    ];
    if (pushed) return Scaffold(appBar: TopBar(context.t('notifications')), body: ListView(padding: const EdgeInsets.only(bottom: 40), children: body));
    return TabPage(body);
  }
}

// ---------- profile ----------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final u = s.user!;
    final p = context.pal;
    final since = '${two(u.since.month)}/${u.since.year}';
    final stats = switch (u.role) {
      Role.tenant => [('${s.myRequests.length}', context.t('requestsN')), ('${s.myRequests.where((r) => r.status == 'completed').length}', context.t('completed')), (since, context.t('memberSince'))],
      Role.owner => [('${s.props.length}', context.t('props')), ('${s.props.values.fold<int>(0, (a, x) => a + x.units)}', context.t('unitsCap')), ('${(s.props.values.fold<int>(0, (a, x) => a + x.occupied) * 100 / s.props.values.fold<int>(0, (a, x) => a + x.units)).round()}%', context.t('occupancy'))],
      Role.tech => [('${u.rating}', context.t('rating')), ('${u.jobs + s.myJobs.where((r) => r.status == 'completed').length}', context.t('jobsDone')), (since, context.t('memberSince'))],
    };
    final roleLine = u.role == Role.tenant && u.propId != null ? '${context.t(u.role.name)} · ${context.L(s.props[u.propId]!.name)} · ${context.t('unit')} ${u.unit}' : context.t(u.role.name);
    Widget row(IconData i, String l, VoidCallback onTap, {Color? c}) =>
        RowTile(onTap: onTap, lead: IconTile(i), body: Text(l, style: ts(14.5, w: FontWeight.w500, c: c)), trailing: Icon(Ic.chevronRight, size: 18, color: p.ink3));
    return TabPage([
      const SizedBox(height: 14),
      Center(child: Avatar(u, size: 76)),
      const SizedBox(height: 10),
      Text(context.L(u.name), textAlign: TextAlign.center, style: ts(21, w: FontWeight.w700, ls: -.3)),
      Directionality(textDirection: TextDirection.ltr, child: Text('+964 ${u.phone.substring(1)}', textAlign: TextAlign.center, style: numStyle.copyWith(fontSize: 14, color: p.ink2))),
      const SizedBox(height: 10),
      Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: p.accentBg, borderRadius: BorderRadius.circular(99)),
          child: Text(roleLine, style: ts(12.5, w: FontWeight.w600, c: p.accentInk)),
        ),
      ),
      const SizedBox(height: 20),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Box(
          pad: const EdgeInsets.symmetric(vertical: 16),
          child: Row(children: [
            for (var i = 0; i < stats.length; i++)
              Expanded(
                child: Container(
                  decoration: BoxDecoration(border: i == 0 ? null : BorderDirectional(start: BorderSide(color: p.line))),
                  child: Column(children: [
                    Text(stats[i].$1, style: numStyle.copyWith(fontSize: 19, fontWeight: FontWeight.w700, color: p.ink)),
                    Text(stats[i].$2, style: ts(12, c: p.ink3)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
      Sect(context.t('account')),
      Group([
        row(Ic.userPen, context.t('editProfile'), () => _editProfile(context)),
        row(Ic.settings, context.t('settings'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
      ]),
      const SizedBox(height: 14),
      Group([
        row(Ic.lifeBuoy, context.t('help'), () => _help(context)),
        row(Ic.logOut, context.t('logout'), () async {
          if (await confirm(context, s.t('logoutQ'), s.t('logoutD'), s.t('logout'))) await s.logout();
        }, c: Brand.bad),
      ]),
      const SampleNote(),
    ]);
  }

  void _editProfile(BuildContext context) {
    final s = context.storeR;
    final ctrl = TextEditingController(text: s.user!.name.of(s.lang));
    sheet(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.t('editProfile'), style: ts(19, w: FontWeight.w700)),
          const SizedBox(height: 18),
          Field(s.t('fullname'), ctrl),
          Field(s.t('phone'), TextEditingController(text: s.user!.phone), ltr: true, number: true, enabled: false),
          Btn(s.t('save'), expand: true, onTap: () async {
            await s.rename(ctrl.text);
            if (c.mounted) Navigator.pop(c);
            if (context.mounted) toast(context, s.t('savedToast'));
          }),
        ]));
  }

  void _help(BuildContext context) {
    final s = context.storeR;
    sheet(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.t('help'), style: ts(19, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(s.t('supportHours'), style: ts(14, c: c.pal.ink2)),
          const SizedBox(height: 16),
          Group(margin: EdgeInsets.zero, [
            RowTile(lead: const IconTile(Ic.phone), body: Directionality(textDirection: TextDirection.ltr, child: SelectableText('+964 770 900 1122', style: numStyle.copyWith(fontSize: 14.5, color: c.pal.ink)))),
            RowTile(lead: const IconTile(Ic.mail), body: SelectableText('support@tenantrepair.iq', style: ts(14.5, c: c.pal.ink))),
          ]),
          const SizedBox(height: 18),
          Btn(s.t('done'), expand: true, onTap: () async => Navigator.pop(c)),
        ]));
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    Widget sw(bool v, ValueChanged<bool> f) => Switch.adaptive(value: v, onChanged: f, activeColor: Colors.white, activeTrackColor: p.accent);
    final dark = s.themeMode == ThemeMode.dark || (s.themeMode == ThemeMode.system && Theme.of(context).brightness == Brightness.dark);
    return Scaffold(
      appBar: TopBar(context.t('settings')),
      body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
        Sect(context.t('prefs')),
        Group([
          RowTile(
            lead: const IconTile(Ic.languages),
            body: Text(context.t('language'), style: ts(14.5, w: FontWeight.w500)),
            trailing: SizedBox(width: 160, child: Seg(items: const [('ar', 'العربية', null), ('en', 'English', null)], value: s.lang, onChanged: s.setLang)),
          ),
          RowTile(lead: const IconTile(Ic.moon), body: Text(context.t('darkMode'), style: ts(14.5, w: FontWeight.w500)), trailing: sw(dark, (v) => s.setTheme(v ? ThemeMode.dark : ThemeMode.light))),
          RowTile(lead: const IconTile(Ic.bellRing), body: Text(context.t('pushN'), style: ts(14.5, w: FontWeight.w500)), trailing: sw(s.pushOn, (v) => s.setPref('push', v))),
          RowTile(lead: const IconTile(Ic.messageSquare), body: Text(context.t('smsN'), style: ts(14.5, w: FontWeight.w500)), trailing: sw(s.smsOn, (v) => s.setPref('sms', v))),
        ]),
        Sect(context.t('about')),
        Group([
          RowTile(lead: const IconTile(Ic.info), body: Text(context.t('version'), style: ts(14.5, w: FontWeight.w500)), trailing: Text('1.0.0', style: numStyle.copyWith(color: p.ink3, fontSize: 13))),
          RowTile(
            lead: const IconTile(Ic.rotateCw),
            body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('resetData'), style: ts(14.5, w: FontWeight.w500)), Text(context.t('resetD'), style: ts(12.5, c: p.ink3))]),
            onTap: () async {
              if (await confirm(context, s.t('resetData'), s.t('resetD'), s.t('resetData'))) {
                if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                await s.resetDemo();
              }
            },
          ),
        ]),
      ]),
    );
  }
}
