import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/scope.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/screens/auth.dart';
import 'ui/shell.dart';
import 'ui/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  runApp(StoreScope(store: store, child: const TenantRepairApp()));
  store.init();
}

class TenantRepairApp extends StatelessWidget {
  const TenantRepairApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return MaterialApp(
      title: 'TenantRepair',
      debugShowCheckedModeBanner: false,
      locale: Locale(s.lang),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      theme: buildTheme(Brightness.light, s.lang),
      darkTheme: buildTheme(Brightness.dark, s.lang),
      themeMode: s.themeMode,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final region = AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Pal.of(context).bg),
          child: child!,
        );
        final mq = MediaQuery.of(context);
        if (mq.size.width <= 600) return region;
        // Wide screens (browser on a laptop): present the app in a phone-sized column.
        const w = 430.0;
        final h = mq.size.height > 940 ? 900.0 : mq.size.height - 24;
        return ColoredBox(
          color: dark ? const Color(0xFF04070F) : const Color(0xFFE7EEF7),
          child: Center(
            child: Container(
              width: w, height: h,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(36),
                boxShadow: const [BoxShadow(color: Color(0x400A1E50), blurRadius: 60, offset: Offset(0, 30), spreadRadius: -20)],
              ),
              child: MediaQuery(data: mq.copyWith(size: Size(w, h), padding: const EdgeInsets.only(top: 20), viewPadding: const EdgeInsets.only(top: 20)), child: region),
            ),
          ),
        );
      },
      home: const Root(),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  bool splashDone = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    Widget child;
    if (s.loadError != null) {
      child = Scaffold(
        key: const ValueKey('err'),
        body: Center(
          child: StateView('error', s.t('errLoad'), s.t('errLoadD'), action: Btn(s.t('retry'), onTap: () async => s.init())),
        ),
      );
    } else if (!s.ready || !splashDone) {
      child = const SplashView(key: ValueKey('splash'));
    } else if (s.user == null) {
      child = const AuthGate(key: ValueKey('auth'));
    } else {
      child = RoleShell(key: ValueKey('shell-${s.user!.id}'));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 450), child: child);
  }
}
