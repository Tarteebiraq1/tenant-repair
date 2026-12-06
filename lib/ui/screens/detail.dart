import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../data/models.dart';
import '../widgets.dart';
import 'common.dart';

/// Request detail for tenants and owners (technicians use JobDetail).
class RequestDetail extends StatelessWidget {
  final int id;
  const RequestDetail(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final r = s.req(id);
    if (r == null) return Scaffold(appBar: const TopBar(''), body: StateView('empty', context.t('emptyT'), ''));
    final owner = s.role == Role.owner;
    final tenant = s.person(r.tenantId);

    List<Widget>? actions;
    if (owner && r.status == 'pending') {
      actions = [
        Expanded(child: Btn(context.t('reject'), kind: BtnKind.ghost, onTap: () => _reject(context, r))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: Btn(context.t('approveAssign'), onTap: () => _approve(context, r))),
      ];
    } else if (owner && r.status == 'review') {
      actions = [
        Expanded(child: Btn(context.t('query'), kind: BtnKind.ghost, onTap: () => _query(context, r))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: Btn(context.t('approveClose'), icon: Ic.check, onTap: () async {
          await s.close(r);
          if (context.mounted) toast(context, s.t('closedToast'));
        })),
      ];
    } else if (owner && ['approved', 'assigned', 'accepted', 'progress'].contains(r.status)) {
      actions = [
        Expanded(child: r.status == 'approved'
            ? Btn(context.t('chooseTech'), icon: Ic.userCheck, onTap: () => _approve(context, r))
            : Btn(context.t('sendRemind'), icon: Ic.bellRing, kind: BtnKind.ghost, onTap: () async {
                await s.remind(r);
                if (context.mounted) toast(context, s.t('sentReminder'), icon: Ic.bellRing);
              })),
      ];
    }

    Widget meta(String k, String v) => Container(
          color: p.surface,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: ts(12, c: p.ink3)), Text(v, style: ts(13.5, w: FontWeight.w600))]),
        );

    return Scaffold(
      appBar: TopBar('TR-${r.id}'),
      bottomNavigationBar: actions == null ? null : ActionBar(actions),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Gallery(r.photos),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [StatusChip(r.status), if (r.urgency == 'urgent') const UrgentTag()]),
            const SizedBox(height: 10),
            Text(context.L(r.title), style: ts(22, w: FontWeight.w700, h: 1.3, ls: -.4)),
            const SizedBox(height: 8),
            Text(context.L(r.desc).isEmpty ? '—' : context.L(r.desc), style: ts(14.5, c: p.ink2, h: 1.7)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              color: p.line2,
              child: Column(children: [
                Row(children: [Expanded(child: meta(context.t('location'), placeOf(context, r))), const SizedBox(width: 1), Expanded(child: meta(context.t('room'), context.L(rooms[r.room]!.$2)))]),
                const SizedBox(height: 1),
                Row(children: [Expanded(child: meta(context.t('category'), context.L(cats[r.cat]!.name))), const SizedBox(width: 1), Expanded(child: meta(context.t('submittedOn'), fmtDate(r.created)))]),
                if (owner) ...[
                  const SizedBox(height: 1),
                  Container(
                    color: p.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      Avatar(tenant, size: 32),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('tenantL'), style: ts(12, c: p.ink3)), Text(context.L(tenant.name), style: ts(13.5, w: FontWeight.w600))])),
                      CallButton(tenant.phone),
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ),
        if (r.status == 'rejected')
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: NoteBox(Ic.circleX, Text.rich(TextSpan(children: [TextSpan(text: '${context.t('tl_rejected')}\n', style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: context.t(r.reason ?? 'rr4'))])), kind: 'bad'),
          ),
        if (r.techId != null) ...[
          Sect(context.t('technician')),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: PersonCard(s.person(r.techId!), extra: r.isActive && r.scheduled != null ? fmtWhen(r.scheduled, s.lang) : null)),
        ],
        if (['review', 'completed'].contains(r.status)) ...[
          Sect(context.t('costs')),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: CostCard(r, ownerView: owner)),
        ],
        if (r.after.isNotEmpty) ...[
          Sect(context.t('beforeAfter')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              Row(children: [
                if (r.before.isNotEmpty) Expanded(child: _tagged(context, r.before.first, context.t('before'))),
                if (r.before.isNotEmpty) const SizedBox(width: 8),
                Expanded(child: _tagged(context, r.after.first, context.t('after'))),
              ]),
              if (context.L(r.notes).isNotEmpty) ...[const SizedBox(height: 10), NoteBox(Ic.notebookPen, Text(context.L(r.notes)))],
            ]),
          ),
        ],
        if (!owner && r.status == 'completed') ...[
          Sect(context.t('rate')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Box(
              pad: const EdgeInsets.symmetric(vertical: 14),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var n = 1; n <= 5; n++)
                  IconButton(
                    onPressed: () async {
                      await s.rate(r, n);
                      if (context.mounted) toast(context, s.t('thanksRate'), icon: Ic.star);
                    },
                    icon: Icon(Ic.star, size: 30, color: n <= r.stars ? const Color(0xFFF2A93B) : p.line),
                  ),
              ]),
            ),
          ),
        ],
        Sect(context.t('timeline')),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Box(pad: const EdgeInsets.all(18), child: TimelineView(r))),
      ]),
    );
  }

  Widget _tagged(BuildContext c, String src, String tag) => AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(fit: StackFit.expand, children: [
            Photo(src),
            PositionedDirectional(
              bottom: 8, start: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xB30A1633), borderRadius: BorderRadius.circular(99)),
                child: Text(tag, style: ts(11, w: FontWeight.w600, c: Colors.white)),
              ),
            ),
          ]),
        ),
      );

  Future<void> _approve(BuildContext context, Req r) async {
    final s = context.storeR;
    const sug = {'plumbing': 50000, 'electrical': 40000, 'ac': 75000, 'carpentry': 45000, 'painting': 90000, 'appliances': 85000};
    const best = {'plumbing': 'm1', 'electrical': 'm2', 'ac': 'm3', 'carpentry': 'm4', 'painting': 'm4', 'appliances': 'm1'};
    final est = TextEditingController(text: fmtNum(r.estimate > 0 ? r.estimate : sug[r.cat] ?? 50000));
    String tech = best[r.cat] ?? s.techs.first.id;
    int slot = 0; // 0 today evening, 1 tomorrow morning, 2 tomorrow afternoon
    String? err;
    final ok = await sheet<bool>(context, (c) => StatefulBuilder(builder: (c, set) {
          final p = c.pal;
          final slots = [(c.t('todayAt'), 20, 0), (c.t('tomorrow'), 10, 0), (c.t('tomorrow'), 16, 0)];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('approveAssign'), style: ts(19, w: FontWeight.w700)),
            Text(c.L(r.title), style: ts(14, c: p.ink2)),
            const SizedBox(height: 18),
            Field(s.t('setEstimate'), est, number: true, suffixText: s.t('iqd'), error: err, onChanged: (v) {
              final n = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), ''));
              final f = n == null ? '' : fmtNum(n);
              if (f != v) est.value = TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
            }),
            Text(s.t('estHint'), style: ts(12, c: p.ink3)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final v in [30000, 50000, 75000, 100000, 150000])
                PillChoice(fmtNum(v), on: est.text == fmtNum(v), onTap: () => set(() => est.text = fmtNum(v))),
            ]),
            const SizedBox(height: 18),
            Text(s.t('scheduled'), style: ts(13, w: FontWeight.w500, c: p.ink2)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < slots.length; i++)
                PillChoice('${slots[i].$1} · ${fmtTime(DateTime(2000, 1, 1, slots[i].$2, slots[i].$3), s.lang)}', on: slot == i, onTap: () => set(() => slot = i)),
            ]),
            const SizedBox(height: 18),
            Text(s.t('chooseTech'), style: ts(13, w: FontWeight.w500, c: p.ink2)),
            const SizedBox(height: 10),
            for (final m in s.techs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Choice(
                  row: true,
                  lead: Avatar(m, size: 36),
                  title: c.L(m.name),
                  sub: '${m.skill == null ? '' : c.L(m.skill!)} · ★ ${m.rating} · ${m.jobs} ${s.t('jobsDone')}',
                  on: tech == m.id,
                  onTap: () => set(() => tech = m.id),
                ),
              ),
            const SizedBox(height: 8),
            Btn(s.t('assignConfirm'), expand: true, onTap: () async {
              final n = int.tryParse(est.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              if (n <= 0) {
                set(() => err = s.t('setEstimate'));
                return;
              }
              final now = DateTime.now();
              final base = slot == 0 ? now : now.add(const Duration(days: 1));
              final when = DateTime(base.year, base.month, base.day, slots[slot].$2, slots[slot].$3);
              await s.approve(r, n, tech, when);
              if (c.mounted) Navigator.pop(c, true);
            }),
          ]);
        }));
    if (ok == true && context.mounted) toast(context, s.t('approvedToast'));
  }

  Future<void> _reject(BuildContext context, Req r) async {
    final s = context.storeR;
    String reason = 'rr1';
    final ok = await sheet<bool>(context, (c) => StatefulBuilder(builder: (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(s.t('rejectTitle'), style: ts(19, w: FontWeight.w700)),
              Text(s.t('rejectD'), style: ts(14, c: c.pal.ink2)),
              const SizedBox(height: 16),
              for (final k in ['rr1', 'rr2', 'rr3', 'rr4'])
                Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(row: true, lead: const SizedBox(), title: s.t(k), on: reason == k, onTap: () => set(() => reason = k))),
              const SizedBox(height: 8),
              Btn(s.t('confirmReject'), kind: BtnKind.danger, expand: true, onTap: () async {
                await s.reject(r, reason);
                if (c.mounted) Navigator.pop(c, true);
              }),
            ])));
    if (ok == true && context.mounted) toast(context, s.t('rejectedToast'));
  }

  Future<void> _query(BuildContext context, Req r) async {
    final s = context.storeR;
    final ctrl = TextEditingController(text: s.lang == 'ar' ? 'التكلفة أعلى من التقدير، هل يمكن توضيح سبب زيادة المواد؟' : 'The cost is above the estimate — can you explain the extra materials?');
    final ok = await sheet<bool>(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.t('query'), style: ts(19, w: FontWeight.w700)),
          Text(s.t('queryD'), style: ts(14, c: c.pal.ink2)),
          const SizedBox(height: 16),
          Field('', ctrl, lines: 4),
          Btn(s.t('send2'), icon: Ic.send, expand: true, onTap: () async {
            if (ctrl.text.trim().isEmpty) return;
            await s.query(r, ctrl.text.trim());
            if (c.mounted) Navigator.pop(c, true);
          }),
        ]));
    if (ok == true && context.mounted) toast(context, s.t('querySent'), icon: Ic.send);
  }
}

