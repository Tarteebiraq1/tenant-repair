import 'package:flutter/material.dart';
import '../../core/icons.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets.dart';

class Logo extends StatelessWidget {
  final double size;
  final bool inverse;
  const Logo({super.key, this.size = 56, this.inverse = false});
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .28),
          gradient: inverse ? null : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.blue600, Brand.sky400]),
          color: inverse ? Colors.white : null,
          boxShadow: inverse ? null : const [BoxShadow(color: Color(0x660F5BE0), blurRadius: 20, offset: Offset(0, 10), spreadRadius: -8)],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Icon(Ic.house, size: size * .58, color: inverse ? Brand.blue600 : Colors.white),
          Padding(padding: EdgeInsets.only(top: size * .16), child: Icon(Ic.check, size: size * .26, color: inverse ? Brand.blue600 : Colors.white)),
        ]),
      );
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.heroGradient),
        child: Stack(children: [
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Logo(size: 84, inverse: true),
                const SizedBox(height: 18),
                const Text('TenantRepair', style: TextStyle(fontFamily: 'Inter', fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -.8)),
                const SizedBox(height: 8),
                Text(s.t('appTag'), style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 15)),
              ]),
            ),
          ),
          const Positioned(left: 0, right: 0, bottom: 64, child: Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)))),
        ]),
      ),
    );
  }
}

/// Onboarding on first launch, then sign in.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool showLogin = false;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: showLogin ? const LoginScreen(key: ValueKey('l')) : Onboarding(key: const ValueKey('o'), onDone: () => setState(() => showLogin = true)),
      );
}

class Onboarding extends StatefulWidget {
  final VoidCallback onDone;
  const Onboarding({super.key, required this.onDone});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int i = 0;
  static const words = ['ob1w', 'ob2w', 'ob3w'];
  static const icons = [Ic.camera, Ic.route, Ic.receipt];
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    Widget word(int j) {
      if (j < 0 || j > 2) return const SizedBox(height: 44);
      if (j == i) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0xB30F5BE0), blurRadius: 24, offset: Offset(0, 12), spreadRadius: -10)]),
              child: Icon(icons[j], color: Colors.white),
            ),
            const SizedBox(width: 14),
            Text(s.t(words[j]), style: ts(46, w: FontWeight.w700, ls: -1.4, h: 1.2)),
          ]),
        );
      }
      return Padding(padding: const EdgeInsetsDirectional.only(start: 66), child: Text(s.t(words[j]), style: ts(34, w: FontWeight.w600, c: p.ink.withOpacity(.16), h: 1.3)));
    }

    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
            child: Row(children: [const Logo(size: 36), const Spacer(), TextButton(onPressed: widget.onDone, child: Text(s.t('skip'), style: ts(14, c: p.ink2)))]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                child: Column(key: ValueKey(i), mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [word(i - 1), word(i), word(i + 1)]),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, 34, 24, 28 + MediaQuery.paddingOf(context).bottom),
            decoration: const BoxDecoration(gradient: Brand.deepGradient, borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(key: ValueKey(i), crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t('ob${i + 1}t'), style: ts(26, w: FontWeight.w700, c: Colors.white, h: 1.25, ls: -.4)),
                  const SizedBox(height: 10),
                  Text(s.t('ob${i + 1}d'), style: ts(15, c: Colors.white.withOpacity(.88), h: 1.65)),
                ]),
              ),
              const SizedBox(height: 22),
              Row(children: [
                for (var j = 0; j < 3; j++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsetsDirectional.only(end: 6),
                    width: j == i ? 24 : 6, height: 6,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(j == i ? 1 : .4), borderRadius: BorderRadius.circular(6)),
                  ),
              ]),
              const SizedBox(height: 22),
              Btn(i < 2 ? s.t('next') : s.t('start'), icon: i < 2 ? Ic.arrowRight : null, kind: BtnKind.white, expand: true, onTap: () async {
                if (i < 2) {
                  setState(() => i++);
                } else {
                  widget.onDone();
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
                }
              }),
              const SizedBox(height: 10),
              Btn(s.t('haveAcc'), kind: BtnKind.glass, expand: true, onTap: () async => widget.onDone()),
            ]),
          ),
        ]),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final ph = TextEditingController(), pw = TextEditingController();
  String? ePh, ePw;
  bool hide = true;

  Future<void> submit() async {
    final s = context.storeR;
    setState(() {
      ePh = AppStore.validPhone(ph.text) ? null : 'errPhone';
      ePw = pw.text.length >= 6 ? null : 'errPass';
    });
    if (ePh != null || ePw != null) return;
    await Future.delayed(const Duration(milliseconds: 500));
    final err = await s.login(ph.text, pw.text);
    if (err != null && mounted) setState(() => ePh = err);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 28, 20, 28), children: [
          const Align(alignment: AlignmentDirectional.centerStart, child: Logo(size: 52)),
          const SizedBox(height: 24),
          Text(s.t('welcome'), style: ts(28, w: FontWeight.w700, ls: -.6)),
          Text(s.t('loginSub'), style: ts(14, c: p.ink2)),
          const SizedBox(height: 26),
          Field(s.t('phone'), ph, hint: '07XX XXX XXXX', prefix: '+964', ltr: true, number: true, type: TextInputType.phone, error: ePh == null ? null : s.t(ePh!)),
          Field(s.t('password'), pw, obscure: hide, ltr: true, error: ePw == null ? null : s.t(ePw!),
              suffix: IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Ic.eye : Ic.eyeOff, size: 20, color: p.ink3))),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotScreen())), child: Text(s.t('forgot'), style: ts(13, w: FontWeight.w500, c: p.accent))),
          ),
          const SizedBox(height: 10),
          Btn(s.t('signin'), expand: true, onTap: submit),
          const SizedBox(height: 28),
          Row(children: [
            Expanded(child: Divider(color: p.line)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(s.t('demoAs'), style: ts(12.5, c: p.ink3))),
            Expanded(child: Divider(color: p.line)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            for (final (r, ic) in const [(Role.tenant, Ic.house), (Role.owner, Ic.buildingTwo), (Role.tech, Ic.wrench)]) ...[
              Expanded(
                child: Box(
                  onTap: () => s.demoLogin(r),
                  pad: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                  child: Column(children: [
                    Container(width: 32, height: 32, decoration: BoxDecoration(color: p.accentBg, shape: BoxShape.circle), child: Icon(ic, size: 16, color: p.accent)),
                    const SizedBox(height: 8),
                    Text(s.t(r.name), textAlign: TextAlign.center, style: ts(12.5, w: FontWeight.w600)),
                  ]),
                ),
              ),
              if (r != Role.tech) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 12),
          Text(s.t('demoHint'), textAlign: TextAlign.center, style: ts(12, c: p.ink3)),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(s.t('noAcc'), style: ts(14, c: p.ink2)),
            TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())), child: Text(s.t('create'), style: ts(14, w: FontWeight.w600, c: p.accent))),
          ]),
        ]),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final n = TextEditingController(), ph = TextEditingController(), pw = TextEditingController();
  Role role = Role.tenant;
  bool agree = true;
  String? eN, ePh, ePw;

  Future<void> submit() async {
    final s = context.storeR;
    setState(() {
      eN = n.text.trim().split(RegExp(r'\s+')).length >= 2 ? null : 'errName';
      ePh = AppStore.validPhone(ph.text) ? null : 'errPhone';
      ePw = pw.text.length >= 6 ? null : 'errPass';
    });
    if (eN != null || ePh != null || ePw != null || !agree) return;
    await Future.delayed(const Duration(milliseconds: 600));
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final err = await s.register(n.text, ph.text, pw.text, role);
    if (err != null) {
      if (mounted) setState(() => ePh = err);
      return;
    }
    nav.popUntil((r) => r.isFirst);
    messenger.showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(s.t('accountCreated'))));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    return Scaffold(
      appBar: const TopBar(''),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Text(s.t('regTitle'), style: ts(28, w: FontWeight.w700, ls: -.6)),
        Text(s.t('regSub'), style: ts(14, c: p.ink2)),
        const SizedBox(height: 22),
        for (final (r, ic) in const [(Role.tenant, Ic.house), (Role.owner, Ic.buildingTwo), (Role.tech, Ic.wrench)])
          Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(row: true, icon: ic, title: s.t(r.name), sub: s.t('${r.name}D'), on: role == r, onTap: () => setState(() => role = r))),
        const SizedBox(height: 12),
        Field(s.t('fullname'), n, hint: s.lang == 'ar' ? 'مثال: علي حسن كاظم' : 'e.g. Ali Hassan Kadhim', error: eN == null ? null : s.t(eN!)),
        Field(s.t('phone'), ph, hint: '07XX XXX XXXX', prefix: '+964', ltr: true, number: true, type: TextInputType.phone, error: ePh == null ? null : s.t(ePh!)),
        Field(s.t('password'), pw, obscure: true, ltr: true, error: ePw == null ? null : s.t(ePw!)),
        Row(children: [
          Checkbox(value: agree, activeColor: p.accent, onChanged: (v) => setState(() => agree = v ?? false)),
          Expanded(child: Text(s.t('agree'), style: ts(13, c: agree ? p.ink2 : Brand.bad))),
        ]),
        const SizedBox(height: 14),
        Btn(s.t('create'), expand: true, onTap: submit),
      ]),
    );
  }
}

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final ph = TextEditingController();
  String? err;
  bool sent = false;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final p = context.pal;
    return Scaffold(
      appBar: const TopBar(''),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: sent
            ? ListView(key: const ValueKey(1), padding: const EdgeInsets.all(20), children: [
                StateView('success', s.t('codeSent'), '${s.t('codeSentD')}\n+964 ${AppStore.normPhone(ph.text).substring(1)}'),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < 6; i++)
                      Container(
                        width: 44, height: 52, margin: const EdgeInsets.symmetric(horizontal: 4),
                        child: TextField(
                          textAlign: TextAlign.center, keyboardType: TextInputType.number, maxLength: 1,
                          style: numStyle.copyWith(fontSize: 20, color: p.ink),
                          onChanged: (v) {
                            if (v.isNotEmpty) FocusScope.of(context).nextFocus();
                          },
                          decoration: InputDecoration(counterText: '', filled: true, fillColor: p.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line))),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 14),
                Text(s.t('resend'), textAlign: TextAlign.center, style: ts(13, c: p.ink3)),
                const SizedBox(height: 20),
                Btn(s.t('backLogin'), expand: true, onTap: () async => Navigator.pop(context)),
              ])
            : ListView(key: const ValueKey(0), padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(width: 56, height: 56, decoration: BoxDecoration(color: p.accentBg, borderRadius: BorderRadius.circular(18)), child: Icon(Ic.keyRound, color: p.accent)),
                ),
                const SizedBox(height: 20),
                Text(s.t('forgotTitle'), style: ts(28, w: FontWeight.w700, ls: -.6)),
                Text(s.t('forgotSub'), style: ts(14, c: p.ink2)),
                const SizedBox(height: 24),
                Field(s.t('phone'), ph, hint: '07XX XXX XXXX', prefix: '+964', ltr: true, number: true, type: TextInputType.phone, error: err == null ? null : s.t(err!)),
                const SizedBox(height: 8),
                Btn(s.t('sendCode'), expand: true, onTap: () async {
                  if (!AppStore.validPhone(ph.text)) {
                    setState(() => err = 'errPhone');
                    return;
                  }
                  await Future.delayed(const Duration(milliseconds: 700));
                  if (mounted) setState(() => sent = true);
                }),
              ]),
      ),
    );
  }
}
