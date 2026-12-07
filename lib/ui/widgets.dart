import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/format.dart';
import '../core/icons.dart';
import '../core/scope.dart';
import '../core/theme.dart';
import '../data/models.dart';

// ---------- text ----------
TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color? c, double? h, double ls = 0}) =>
    TextStyle(fontSize: size, fontWeight: w, color: c, height: h, letterSpacing: ls);

const numStyle = TextStyle(fontFamily: 'Inter', fontFeatures: [FontFeature.tabularFigures()]);

class Money extends StatelessWidget {
  final num amount;
  final double size;
  final FontWeight w;
  final Color? c;
  const Money(this.amount, {super.key, this.size = 14, this.w = FontWeight.w600, this.c});
  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: fmtNum(amount), style: numStyle.copyWith(fontSize: size, fontWeight: w)),
          TextSpan(text: ' ${context.t('iqd')}', style: TextStyle(fontSize: size * .8, fontWeight: FontWeight.w500)),
        ]),
        style: TextStyle(color: c ?? context.pal.ink),
      );
}

// ---------- surfaces ----------
class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? pad;
  final VoidCallback? onTap;
  final Color? color;
  final BoxBorder? border;
  final double radius;
  const Box({super.key, required this.child, this.pad, this.onTap, this.color, this.border, this.radius = 22});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final br = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(color: color ?? p.surface, borderRadius: br, boxShadow: p.sh1, border: border ?? Border.all(color: p.line2)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: br, onTap: onTap, child: Padding(padding: pad ?? EdgeInsets.zero, child: child)),
      ),
    );
  }
}

class HeroCard extends StatelessWidget {
  final Widget child;
  const HeroCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: Brand.heroGradient,
          boxShadow: const [BoxShadow(color: Color(0x8C0F5BE0), blurRadius: 44, offset: Offset(0, 22), spreadRadius: -20)],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          PositionedDirectional(
            end: -90, bottom: -150,
            child: Container(width: 300, height: 300, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)]))),
          ),
          Padding(padding: const EdgeInsets.all(22), child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child)),
        ]),
      );
}

class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry pad;
  const Glass({super.key, required this.child, this.pad = const EdgeInsets.all(12)});
  @override
  Widget build(BuildContext context) => Container(
        padding: pad,
        decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(.28))),
        child: child,
      );
}

// ---------- buttons ----------
enum BtnKind { dark, blue, white, ghost, glass, danger }

class Btn extends StatefulWidget {
  final String label;
  final IconData? icon;
  final BtnKind kind;
  final Future<void> Function()? onTap;
  final bool expand, small, enabled;
  const Btn(this.label, {super.key, this.icon, this.kind = BtnKind.dark, this.onTap, this.expand = false, this.small = false, this.enabled = true});
  @override
  State<Btn> createState() => _BtnState();
}

class _BtnState extends State<Btn> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg, bd) = switch (widget.kind) {
      BtnKind.dark => (p.btn, p.btnInk, null),
      BtnKind.blue => (Brand.blue600, Colors.white, null),
      BtnKind.white => (Colors.white, Brand.navy, null),
      BtnKind.ghost => (p.surface, p.ink, p.line),
      BtnKind.glass => (Colors.white.withOpacity(.16), Colors.white, Colors.white.withOpacity(.35)),
      BtnKind.danger => (p.badBg, Brand.bad, null),
    };
    final on = widget.enabled && widget.onTap != null && !busy;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: widget.enabled ? 1 : .45,
      child: SizedBox(
        height: widget.small ? 42 : 54,
        width: widget.expand ? double.infinity : null,
        child: Material(
          color: bg,
          shape: StadiumBorder(side: bd == null ? BorderSide.none : BorderSide(color: bd)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: on
                ? () async {
                    setState(() => busy = true);
                    try {
                      await widget.onTap!();
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  }
                : null,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.small ? 16 : 22),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (busy)
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                else ...[
                  if (widget.icon != null) ...[Icon(widget.icon, size: 18, color: fg), const SizedBox(width: 8)],
                  Flexible(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(widget.small ? 13.5 : 15, w: FontWeight.w600, c: fg))),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool dot;
  final double size;
  final String? tip;
  const CircleBtn(this.icon, {super.key, this.onTap, this.dot = false, this.size = 44, this.tip});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: tip,
      child: Material(
        color: p.surface,
        shape: CircleBorder(side: BorderSide(color: p.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size, height: size,
            child: Stack(alignment: Alignment.center, children: [
              Icon(icon, size: 20, color: p.ink),
              if (dot) PositionedDirectional(top: 10, end: 11, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: Brand.bad, shape: BoxShape.circle, border: Border.all(color: p.surface, width: 2)))),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------- status ----------
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg) = switch (status) {
      'pending' => (p.warnBg, Brand.warn),
      'progress' => (p.accent, Colors.white),
      'review' => (p.surface3, p.ink),
      'completed' => (p.okBg, Brand.ok),
      'rejected' => (p.badBg, Brand.bad),
      _ => (p.accentBg, p.accentInk),
    };
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        status == 'progress' ? const _Pulse(color: Colors.white) : Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(context.t('st_$status'), style: ts(12, w: FontWeight.w600, c: fg)),
      ]),
    );
  }
}

class _Pulse extends StatefulWidget {
  final Color color;
  const _Pulse({required this.color});
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: .35).animate(c),
        child: Container(width: 6, height: 6, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
      );
}

class UrgentTag extends StatelessWidget {
  const UrgentTag({super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Ic.flame, size: 13, color: Brand.bad),
        const SizedBox(width: 3),
        Text(context.t('u_urgent'), style: ts(11.5, w: FontWeight.w600, c: Brand.bad)),
      ]);
}

// ---------- avatar & photos ----------
class Avatar extends StatelessWidget {
  final AppUser user;
  final double size;
  const Avatar(this.user, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final tints = p.dark
        ? const [(Color(0xFF13254A), Color(0xFF8DB8FA)), (Color(0xFF10304D), Color(0xFF8CC4F5)), (Color(0xFF1B2640), Color(0xFFAFC0E2)), (Color(0xFF0E2E24), Color(0xFF6FD3A8))]
        : const [(Color(0xFFEEF4FD), Color(0xFF0B4BC0)), (Color(0xFFE3F1FD), Color(0xFF1668B8)), (Color(0xFFE8ECF6), Color(0xFF33476E)), (Color(0xFFE6F6EF), Color(0xFF0C7A52))];
    final (bg, fg) = tints[user.tint % 4];
    final parts = context.L(user.name).replaceFirst(RegExp(r'^(Al-|ال)'), '').split(' ');
    final ini = context.ar ? parts.first.characters.first : parts.take(2).map((w) => w.isEmpty ? '' : w.characters.first).join();
    return Container(
      width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(ini, style: ts(size * .34, w: FontWeight.w600, c: fg)),
    );
  }
}

class Photo extends StatelessWidget {
  final String src;
  final BoxFit fit;
  const Photo(this.src, {super.key, this.fit = BoxFit.cover});
  @override
  Widget build(BuildContext context) {
    final err = Container(color: context.pal.surface3, alignment: Alignment.center, child: Icon(Ic.image, color: context.pal.ink3));
    if (src.startsWith('asset:')) {
      return Image.asset('assets/photos/${src.substring(6)}.jpg', fit: fit, errorBuilder: (_, __, ___) => err);
    }
    if (src.startsWith('data:')) {
      return Image.memory(base64Decode(src.substring(src.indexOf(',') + 1)), fit: fit, cacheWidth: 900, errorBuilder: (_, __, ___) => err);
    }
    if (kIsWeb) return err;
    return Image.file(File(src), fit: fit, cacheWidth: 900, errorBuilder: (_, __, ___) => err);
  }
}

class PhotoThumb extends StatelessWidget {
  final String src;
  final double size, radius;
  const PhotoThumb(this.src, {super.key, this.size = 58, this.radius = 14});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(width: size, height: size, child: Photo(src)));
}

class Gallery extends StatelessWidget {
  final List<String> photos;
  const Gallery(this.photos, {super.key});
  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    final w = MediaQuery.sizeOf(context).width;
    return SizedBox(
      height: (w * .76) * .75,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const PageScrollPhysics().applyTo(const BouncingScrollPhysics()),
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (c, i) => GestureDetector(
          onTap: () => Navigator.of(c).push(PageRouteBuilder(opaque: false, barrierColor: Colors.black87, pageBuilder: (_, __, ___) => _Viewer(photos, i))),
          child: Hero(
            tag: 'ph-${photos[i]}-$i',
            child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(width: photos.length == 1 ? w - 40 : w * .76, child: Photo(photos[i]))),
          ),
        ),
      ),
    );
  }
}

class _Viewer extends StatelessWidget {
  final List<String> photos;
  final int start;
  const _Viewer(this.photos, this.start);
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(children: [
            PageView.builder(
              controller: PageController(initialPage: start),
              itemCount: photos.length,
              itemBuilder: (_, i) => InteractiveViewer(child: Center(child: Hero(tag: 'ph-${photos[i]}-$i', child: Photo(photos[i], fit: BoxFit.contain)))),
            ),
            PositionedDirectional(top: 8, end: 12, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Ic.x, color: Colors.white))),
          ]),
        ),
      );
}

/// Camera / gallery picker with a styled bottom sheet. Returns stored file paths.
Future<List<String>> pickPhotos(BuildContext context, {bool multi = true, int max = 6}) async {
  final s = context.storeR;
  final src = await sheet<ImageSource>(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(s.t('cameraOrGallery'), style: ts(19, w: FontWeight.w700)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _PickOpt(Ic.camera, s.t('fromCamera'), () => Navigator.pop(c, ImageSource.camera))),
          const SizedBox(width: 10),
          Expanded(child: _PickOpt(Ic.imagePlus, s.t('fromGallery'), () => Navigator.pop(c, ImageSource.gallery))),
        ]),
      ]));
  if (src == null) return [];
  try {
    final picker = ImagePicker();
    final List<XFile> files;
    if (src == ImageSource.gallery && multi) {
      files = await picker.pickMultiImage(maxWidth: kIsWeb ? 1024 : 1600, imageQuality: kIsWeb ? 70 : 82);
    } else {
      final f = await picker.pickImage(source: src, maxWidth: kIsWeb ? 1024 : 1600, imageQuality: kIsWeb ? 70 : 82);
      files = f == null ? [] : [f];
    }
    final out = <String>[];
    for (final f in files.take(max)) {
      out.add(await s.storePhoto(f));
    }
    return out;
  } catch (_) {
    if (context.mounted) toast(context, s.t('photoErr'), icon: Ic.circleAlert);
    return [];
  }
}

class _PickOpt extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickOpt(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => Box(
        onTap: onTap,
        pad: const EdgeInsets.symmetric(vertical: 22),
        color: context.pal.accentBg,
        border: Border.all(color: context.pal.line),
        child: Column(children: [Icon(icon, color: context.pal.accent, size: 26), const SizedBox(height: 8), Text(label, style: ts(14, w: FontWeight.w600))]),
      );
}

// ---------- layout ----------
class Sect extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  const Sect(this.title, {super.key, this.action, this.onAction, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
        child: Row(children: [
          Expanded(child: Text(title, style: ts(16, w: FontWeight.w600, ls: -.1))),
          if (trailing != null) trailing!,
          if (action != null)
            GestureDetector(onTap: onAction, behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.all(4), child: Text(action!, style: ts(13, w: FontWeight.w500, c: context.pal.accent)))),
        ]),
      );
}

class PageTitle extends StatelessWidget {
  final String title;
  final String? sub;
  final Widget? trailing;
  const PageTitle(this.title, {super.key, this.sub, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(28, w: FontWeight.w700, ls: -.6, h: 1.2)),
              if (sub != null) Text(sub!, style: ts(14, c: context.pal.ink2)),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class TopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? trailing;
  final IconData leading;
  final VoidCallback? onLeading;
  const TopBar(this.title, {super.key, this.trailing, this.leading = Ic.chevronLeft, this.onLeading});
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: Row(children: [
            CircleBtn(leading, onTap: onLeading ?? () => Navigator.maybePop(context), tip: context.t('back')),
            Expanded(child: Text(title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(17, w: FontWeight.w600))),
            trailing ?? const SizedBox(width: 44),
          ]),
        ),
      );
}

class FilterTabs extends StatelessWidget {
  final List<(String, String, int?)> items; // key, label, count
  final String value;
  final ValueChanged<String> onChanged;
  final bool pills;
  const FilterTabs({super.key, required this.items, required this.value, required this.onChanged, this.pills = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: pills ? 36 : 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (c, i) {
          final (k, l, n) = items[i];
          final on = k == value;
          final bg = pills ? (on ? p.accentBg : p.surface) : (on ? p.btn : p.surface);
          final fg = pills ? (on ? p.accentInk : p.ink2) : (on ? p.btnInk : p.ink2);
          final bd = pills ? (on ? p.accent : p.line) : (on ? p.btn : p.line);
          return Material(
            color: bg,
            shape: StadiumBorder(side: BorderSide(color: bd, width: pills ? 1.4 : 1)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onChanged(k),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(l, style: ts(pills ? 12.5 : 13.5, w: FontWeight.w500, c: fg)),
                    if (n != null) ...[const SizedBox(width: 6), Text('$n', style: numStyle.copyWith(fontSize: 11, color: fg.withOpacity(.7)))],
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class Seg extends StatelessWidget {
  final List<(String, String, IconData?)> items;
  final String value;
  final ValueChanged<String> onChanged;
  const Seg({super.key, required this.items, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.line)),
      child: Row(children: [
        for (final (k, l, ic) in items)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(k),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 36,
                decoration: BoxDecoration(color: k == value ? p.btn : Colors.transparent, borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (ic != null) ...[Icon(ic, size: 16, color: k == value ? p.btnInk : p.ink2), const SizedBox(width: 6)],
                  Flexible(child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13, w: FontWeight.w500, c: k == value ? p.btnInk : p.ink2))),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

class Choice extends StatelessWidget {
  final IconData? icon;
  final Widget? lead;
  final String title;
  final String? sub;
  final bool on, row;
  final VoidCallback onTap;
  const Choice({super.key, this.icon, this.lead, required this.title, this.sub, required this.on, required this.onTap, this.row = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ic = lead ??
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 40, height: 40,
          decoration: BoxDecoration(color: on ? p.accent : p.surface3, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: on ? Colors.white : p.ink2),
        );
    final txt = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(title, style: ts(14, w: FontWeight.w600)),
      if (sub != null) Text(sub!, style: ts(12, c: p.ink3)),
    ]);
    final check = AnimatedScale(
      scale: on ? 1 : 0, duration: const Duration(milliseconds: 200),
      child: Container(width: 22, height: 22, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle), child: const Icon(Ic.check, size: 13, color: Colors.white)),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(color: on ? p.accentBg : p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: on ? p.accent : p.line, width: 1.5)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(row ? 12 : 16),
            child: row
                ? Row(children: [ic, const SizedBox(width: 12), Expanded(child: txt), check])
                : Stack(children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ic, const SizedBox(height: 12), txt]),
                    PositionedDirectional(top: 0, end: 0, child: check),
                  ]),
          ),
        ),
      ),
    );
  }
}

class PillChoice extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;
  const PillChoice(this.label, {super.key, required this.on, required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: on ? p.accentBg : p.surface,
      shape: StadiumBorder(side: BorderSide(color: on ? p.accent : p.line, width: 1.5)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 15, color: on ? p.accentInk : p.ink2), const SizedBox(width: 6)],
            Text(label, style: ts(13.5, w: FontWeight.w500, c: on ? p.accentInk : p.ink2)),
          ]),
        ),
      ),
    );
  }
}

class Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String? hint, error, prefix, suffixText;
  final bool obscure, ltr, number, enabled;
  final int lines;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final TextInputType? type;
  const Field(this.label, this.ctrl,
      {super.key, this.hint, this.error, this.prefix, this.suffixText, this.obscure = false, this.ltr = false, this.number = false, this.lines = 1, this.suffix, this.onChanged, this.type, this.enabled = true});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
    final input = TextField(
      controller: ctrl,
      obscureText: obscure,
      enabled: enabled,
      minLines: lines,
      maxLines: obscure ? 1 : lines,
      onChanged: onChanged,
      keyboardType: type ?? (number ? TextInputType.number : null),
      textDirection: ltr ? TextDirection.ltr : null,
      style: (number ? numStyle : const TextStyle()).copyWith(fontSize: 16, color: p.ink),
      decoration: InputDecoration(
        isDense: false,
        hintText: hint,
        hintStyle: TextStyle(color: p.ink3),
        filled: true,
        fillColor: enabled ? p.surface : p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        prefixIcon: prefix == null ? null : Padding(padding: const EdgeInsetsDirectional.only(start: 16, end: 8), child: Text(prefix!, style: numStyle.copyWith(color: p.ink3, fontSize: 15))),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffix ?? (suffixText == null ? null : Padding(padding: const EdgeInsetsDirectional.only(end: 16, start: 8), child: Text(suffixText!, style: TextStyle(color: p.ink3, fontSize: 14)))),
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        border: b(p.line), enabledBorder: b(error != null ? Brand.bad : p.line), disabledBorder: b(p.line2),
        focusedBorder: b(error != null ? Brand.bad : p.accent, 1.6),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(label, style: ts(13, w: FontWeight.w500, c: p.ink2))),
        ltr ? Directionality(textDirection: TextDirection.ltr, child: input) : input,
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [const Icon(Ic.circleAlert, size: 14, color: Brand.bad), const SizedBox(width: 6), Expanded(child: Text(error!, style: ts(12.5, c: Brand.bad)))]),
          ),
      ]),
    );
  }
}

class NoteBox extends StatelessWidget {
  final IconData icon;
  final Widget child;
  final String kind; // info, warn, bad, ok, neutral
  const NoteBox(this.icon, this.child, {super.key, this.kind = 'info'});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg) = switch (kind) {
      'warn' => (p.warnBg, Brand.warn),
      'bad' => (p.badBg, Brand.bad),
      'ok' => (p.okBg, Brand.ok),
      'neutral' => (p.surface3, p.ink2),
      _ => (p.accentBg, p.accentInk),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 19, color: fg),
        const SizedBox(width: 12),
        Expanded(child: DefaultTextStyle.merge(style: ts(13.5, c: fg, h: 1.55), child: child)),
      ]),
    );
  }
}

class Kpi extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final String tone;
  final VoidCallback? onTap;
  const Kpi(this.icon, this.value, this.label, {super.key, this.tone = 'blue', this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg) = switch (tone) {
      'warn' => (p.warnBg, Brand.warn),
      'ok' => (p.okBg, Brand.ok),
      'navy' => (p.surface3, p.ink),
      _ => (p.accentBg, p.accent),
    };
    return Box(
      onTap: onTap,
      pad: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 18, color: fg)),
        const SizedBox(height: 14),
        Text(value, style: numStyle.copyWith(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.5, height: 1.1, color: p.ink)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, c: p.ink2)),
      ]),
    );
  }
}

class KpiGrid extends StatelessWidget {
  final List<Widget> children;
  const KpiGrid(this.children, {super.key});
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(Row(children: [
        Expanded(child: children[i]),
        const SizedBox(width: 12),
        Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
      ]));
      if (i + 2 < children.length) rows.add(const SizedBox(height: 12));
    }
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: rows));
  }
}

class RowTile extends StatelessWidget {
  final Widget lead;
  final Widget body;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool tinted;
  const RowTile({super.key, required this.lead, required this.body, this.trailing, this.onTap, this.tinted = false});
  @override
  Widget build(BuildContext context) => Material(
        color: tinted ? context.pal.accent.withOpacity(.04) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [lead, const SizedBox(width: 12), Expanded(child: body), if (trailing != null) ...[const SizedBox(width: 8), trailing!]]),
          ),
        ),
      );
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final String tone;
  const IconTile(this.icon, {super.key, this.tone = 'neutral'});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg) = switch (tone) {
      'blue' => (p.accentBg, p.accent),
      'warn' => (p.warnBg, Brand.warn),
      'ok' => (p.okBg, Brand.ok),
      'navy' => (p.surface3, p.ink),
      _ => (p.surface3, p.ink2),
    };
    return Container(width: 36, height: 36, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 18, color: fg));
  }
}

/// A rounded card holding rows separated by hairlines.
class Group extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry margin;
  const Group(this.children, {super.key, this.margin = const EdgeInsets.symmetric(horizontal: 20)});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(Divider(height: 1, thickness: 1, color: p.line2));
      items.add(children[i]);
    }
    return Padding(padding: margin, child: Box(child: ClipRRect(borderRadius: BorderRadius.circular(22), child: Column(children: items))));
  }
}

// ---------- states ----------
class StateView extends StatelessWidget {
  final String kind; // empty, bell, error, success
  final String title, body;
  final Widget? action;
  const StateView(this.kind, this.title, this.body, {super.key, this.action});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (IconData ic, Color bg, Color fg) = switch (kind) {
      'error' => (Ic.wifiOff, p.badBg, Brand.bad),
      'bell' => (Ic.bell, p.accentBg, p.accent),
      'success' => (Ic.check, p.accentBg, Colors.white),
      _ => (Ic.clipboardList, p.accentBg, p.accent),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 44),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 112, height: 112, decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: kind == 'success'
              ? Container(width: 72, height: 72, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle), child: Icon(ic, color: fg, size: 36))
              : Icon(ic, size: 44, color: fg),
        ),
        const SizedBox(height: 18),
        Text(title, textAlign: TextAlign.center, style: ts(18, w: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: ts(14, c: p.ink2, h: 1.55)),
        if (action != null) ...[const SizedBox(height: 18), action!],
      ]),
    );
  }
}

class Skel extends StatefulWidget {
  final double h;
  final double? w;
  final double r;
  const Skel({super.key, required this.h, this.w, this.r = 12});
  @override
  State<Skel> createState() => _SkelState();
}

class _SkelState extends State<Skel> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: .5, end: 1.0).animate(c),
        child: Container(width: widget.w, height: widget.h, decoration: BoxDecoration(color: context.pal.surface3, borderRadius: BorderRadius.circular(widget.r))),
      );
}

class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                pad: const EdgeInsets.all(14),
                child: Row(children: [
                  const Skel(h: 58, w: 58, r: 14),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [Skel(h: 14), SizedBox(height: 9), Skel(h: 11, w: 120), SizedBox(height: 9), Skel(h: 22, w: 90, r: 99)])),
                ]),
              ),
            ),
        ]),
      );
}

/// Shows a short skeleton the first time a list screen opens in a session, like a real fetch.
class Loaded extends StatefulWidget {
  final String id;
  final WidgetBuilder builder;
  const Loaded(this.id, {super.key, required this.builder});
  static final _seen = <String>{};
  @override
  State<Loaded> createState() => _LoadedState();
}

class _LoadedState extends State<Loaded> {
  @override
  void initState() {
    super.initState();
    if (!Loaded._seen.contains(widget.id)) {
      Future.delayed(const Duration(milliseconds: 450), () {
        Loaded._seen.add(widget.id);
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: Loaded._seen.contains(widget.id) ? KeyedSubtree(key: const ValueKey(1), child: widget.builder(context)) : const ListSkeleton(key: ValueKey(0)),
      );
}

// ---------- overlays ----------
void toast(BuildContext context, String msg, {IconData icon = Ic.circleCheck}) {
  final p = context.pal;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.dark ? const Color(0xFFEAF0FB) : Brand.navy,
      shape: const StadiumBorder(),
      elevation: 8,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 100),
      duration: const Duration(milliseconds: 2600),
      content: Row(children: [
        Icon(icon, size: 18, color: const Color(0xFF5BD39E)),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: ts(13.5, w: FontWeight.w500, c: p.dark ? Brand.navy : Colors.white))),
      ]),
    ));
}

Future<T?> sheet<T>(BuildContext context, WidgetBuilder b) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.pal.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 40, height: 5, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: c.pal.line, borderRadius: BorderRadius.circular(5)))),
            b(c),
          ]),
        ),
      ),
    );

Future<bool> confirm(BuildContext context, String title, String body, String yes, {bool danger = true}) async {
  final s = context.storeR;
  final r = await sheet<bool>(context, (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: ts(19, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(body, style: ts(14, c: c.pal.ink2)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Btn(s.t('cancel'), kind: BtnKind.ghost, onTap: () async => Navigator.pop(c, false))),
          const SizedBox(width: 10),
          Expanded(child: Btn(yes, kind: danger ? BtnKind.danger : BtnKind.dark, onTap: () async => Navigator.pop(c, true))),
        ]),
      ]));
  return r ?? false;
}

/// Bottom action bar for detail screens.
class ActionBar extends StatelessWidget {
  final List<Widget> children;
  const ActionBar(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [context.pal.bg, context.pal.bg, context.pal.bg.withOpacity(0)], stops: const [0, .7, 1]),
        ),
        child: Row(children: children),
      );
}

// ---------- charts ----------
class BarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final int highlight;
  final double height;
  const BarChart({super.key, required this.values, required this.labels, required this.highlight, this.height = 160});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final mx = values.fold<int>(1, (a, b) => a > b ? a : b) * 1.12;
    return SizedBox(
      height: height,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: values.length > 8 ? 3 : 5),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (i == highlight)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(color: p.btn, borderRadius: BorderRadius.circular(7)),
                    child: Text(fmtK(values[i]), style: numStyle.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, color: p.btnInk)),
                  ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: values[i] / mx),
                  duration: Duration(milliseconds: 500 + i * 40),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Container(
                    height: ((height - 54) * v).clamp(5.0, height).toDouble(),
                    constraints: const BoxConstraints(maxWidth: 34),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: i == highlight ? null : (p.dark ? const Color(0xFF1A2C4E) : Brand.blue100),
                      gradient: i == highlight ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Brand.sky400, Brand.blue600]) : null,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(labels[i], maxLines: 1, overflow: TextOverflow.clip, style: ts(11, w: i == highlight ? FontWeight.w600 : FontWeight.w400, c: i == highlight ? p.ink : p.ink3)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class HBar extends StatelessWidget {
  final String label;
  final String value;
  final double frac;
  final Color? color;
  final IconData? icon;
  const HBar({super.key, required this.label, required this.value, required this.frac, this.color, this.icon});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (icon != null) ...[Icon(icon, size: 16, color: p.ink2), const SizedBox(width: 8)],
          Expanded(child: Text(label, style: ts(13))),
          Text(value, style: numStyle.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink)),
        ]),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 8,
            color: p.surface3,
            alignment: AlignmentDirectional.centerStart,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: frac.clamp(0.0, 1.0).toDouble()),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FractionallySizedBox(widthFactor: v, child: Container(decoration: BoxDecoration(color: color ?? p.accent, borderRadius: BorderRadius.circular(8)))),
            ),
          ),
        ),
      ]),
    );
  }
}
