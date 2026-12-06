import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../core/icons.dart';
import '../core/scope.dart';
import '../data/models.dart';
import 'screens/common.dart';
import 'screens/owner.dart';
import 'screens/tech.dart';
import 'screens/tenant.dart';

class _Tab {
  final String id, label;
  final IconData icon;
  const _Tab(this.id, this.label, this.icon);
}

/// Lets any screen switch the active tab (optionally with a filter).
class ShellScope extends InheritedWidget {
  final void Function(String tab, [String? filter]) goTab;
  const ShellScope({super.key, required this.goTab, required super.child});
  static ShellScope of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<ShellScope>()!;
  @override
  bool updateShouldNotify(ShellScope old) => false;
}

class RoleShell extends StatefulWidget {
  const RoleShell({super.key});
  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int index = 0;
  final filters = <String, String>{};
  int filterTick = 0;

  List<_Tab> tabs(Role r) => switch (r) {
        Role.tenant => const [_Tab('home', 'home', Ic.house), _Tab('requests', 'requests', Ic.clipboardList), _Tab('+', '', Ic.plus), _Tab('alerts', 'alerts', Ic.bell), _Tab('profile', 'profile', Ic.circleUserRound)],
        Role.owner => const [_Tab('home', 'home', Ic.layoutGrid), _Tab('requests', 'requests', Ic.inbox), _Tab('props', 'props', Ic.buildingTwo), _Tab('analytics', 'analytics', Ic.chartColumn), _Tab('profile', 'profile', Ic.circleUserRound)],
        Role.tech => const [_Tab('home', 'home', Ic.house), _Tab('jobs', 'jobs', Ic.briefcase), _Tab('alerts', 'alerts', Ic.bell), _Tab('profile', 'profile', Ic.circleUserRound)],
      };

  Widget page(Role r, String id) {
    final f = filters[id];
    final k = ValueKey('$id-$f-$filterTick');
    return switch ((r, id)) {
      (Role.tenant, 'home') => const TenantHome(),
      (Role.tenant, 'requests') => TenantRequests(key: k, filter: f),
      (Role.owner, 'home') => const OwnerHome(),
      (Role.owner, 'requests') => OwnerInbox(key: k, filter: f),
      (Role.owner, 'props') => PropertiesScreen(key: k, view: f),
      (Role.owner, 'analytics') => const AnalyticsScreen(),
      (Role.tech, 'home') => const TechHome(),
      (Role.tech, 'jobs') => TechJobs(key: k, filter: f),
      (_, 'alerts') => const NotificationsScreen(),
      (_, 'profile') => const ProfileScreen(),
      _ => const SizedBox(),
    };
  }

  void goTab(String id, [String? filter]) {
    final i = tabs(context.storeR.role).indexWhere((t) => t.id == id);
    if (i < 0) return;
    setState(() {
      if (filter != null) {
        filters[id] = filter;
        filterTick++;
      }
      index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    final ts = tabs(s.role);
    final pages = [for (final t in ts) t.id == '+' ? const SizedBox() : page(s.role, t.id)];
    return ShellScope(
      goTab: goTab,
      child: PopScope(
        canPop: index == 0,
        onPopInvokedWithResult: (did, _) {
          if (!did) setState(() => index = 0);
        },
        child: Scaffold(
          extendBody: true,
          body: IndexedStack(index: index, children: pages),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 72,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(color: p.surface.withOpacity(.9), borderRadius: BorderRadius.circular(26), border: Border.all(color: p.line)),
                  child: Row(children: [
                    for (var i = 0; i < ts.length; i++)
                      ts[i].id == '+'
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Material(
                                color: p.btn,
                                borderRadius: BorderRadius.circular(20),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => openNewRequest(context),
                                  child: SizedBox(width: 56, height: 56, child: Icon(Ic.plus, color: p.btnInk, size: 24)),
                                ),
                              ),
                            )
                          : Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => setState(() => index = i),
                                child: SizedBox(
                                  height: 60,
                                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Stack(clipBehavior: Clip.none, children: [
                                      Icon(ts[i].icon, size: 22, color: i == index ? p.accent : p.ink3),
                                      if (ts[i].id == 'alerts' && s.unread > 0)
                                        PositionedDirectional(top: -2, end: -4, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFE0464B), shape: BoxShape.circle))),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(s.t(ts[i].label), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: i == index ? p.accent : p.ink3)),
                                  ]),
                                ),
                              ),
                            ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
