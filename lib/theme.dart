import 'package:flutter/material.dart';
import 'models.dart';

class C {
  static const Color bg = Color(0xFF040813);
  static const Color bg2 = Color(0xFF0A1226);
  static const Color card = Color(0xFF0E1830);
  static const Color blue = Color(0xFF19B5FF);
  static const Color blueDeep = Color(0xFF0A58FF);
  static const Color gold = Color(0xFFFFC94D);
  static const Color text = Color(0xFFE8F1FF);
  static const Color muted = Color(0xFF8396B8);
  static const Color ok = Color(0xFF2EE6A6);
  static const Color bad = Color(0xFFFF4D6D);
}

Color a(Color c, double o) => c.withAlpha((o * 255).round());

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.blue,
      secondary: C.gold,
      surface: C.card,
      error: C.bad,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(color: C.text, fontSize: 18, fontWeight: FontWeight.w800),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.bg2,
      indicatorColor: a(C.blue, 0.22),
      height: 70,
      labelTextStyle: WidgetStateProperty.resolveWith((Set<WidgetState> s) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: s.contains(WidgetState.selected) ? C.blue : C.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? C.blue : C.muted)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.card,
      contentTextStyle: const TextStyle(color: C.text),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class NeonBackground extends StatelessWidget {
  final Widget child;
  const NeonBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Stack(children: <Widget>[
      Positioned.fill(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: <Color>[C.bg2, C.bg]),
          ),
        ),
      ),
      Positioned(
        top: -120,
        right: -80,
        child: Container(
          width: 320,
          height: 320,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: <Color>[a(C.blue, 0.20), Colors.transparent])),
        ),
      ),
      Positioned(
        bottom: -140,
        left: -100,
        child: Container(
          width: 320,
          height: 320,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: <Color>[a(C.gold, 0.10), Colors.transparent])),
        ),
      ),
      Positioned.fill(child: child),
    ]);
  }
}

/// صفحة مستقلة (للصفحات المفتوحة من القائمة أو من نتيجة).
class AppPage extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final Widget child;
  const AppPage({super.key, required this.title, required this.child, this.actions = const <Widget>[]});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(title: Text(title), actions: actions),
      body: NeonBackground(child: SafeArea(top: false, child: child)),
    );
  }
}

class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? glow;
  final VoidCallback? onTap;
  final double radius;
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.glow, this.onTap, this.radius = 20});
  @override
  Widget build(BuildContext context) {
    final Color g = glow ?? C.blue;
    final BorderRadius br = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: <BoxShadow>[BoxShadow(color: a(g, 0.10), blurRadius: 18, spreadRadius: 0)],
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: <Color>[a(C.card, 0.95), a(C.bg2, 0.88)]),
            border: Border.all(color: a(g, 0.28)),
          ),
          child: InkWell(
            borderRadius: br,
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class NeonButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  final bool gold;
  const NeonButton({super.key, required this.label, this.icon, this.onTap, this.busy = false, this.gold = false});
  @override
  Widget build(BuildContext context) {
    final List<Color> colors = gold ? <Color>[C.gold, const Color(0xFFFF9F1C)] : <Color>[C.blue, C.blueDeep];
    final bool off = onTap == null || busy;
    return Opacity(
      opacity: off ? 0.6 : 1,
      child: Container(
        height: 66,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: colors),
          boxShadow: <BoxShadow>[BoxShadow(color: a(colors.first, 0.45), blurRadius: 22)],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: busy ? null : onTap,
            child: Center(
              child: busy
                  ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                      if (icon != null) Icon(icon, color: gold ? Colors.black : Colors.white),
                      if (icon != null) const SizedBox(width: 10),
                      Flexible(
                        child: Text(label,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: gold ? Colors.black : Colors.white)),
                      ),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.icon, required this.value, required this.label, this.color = C.blue, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Glass(
      glow: color,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: <Widget>[
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: a(color, 0.14), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
        ),
        Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

Color statusColor(String s) {
  if (s == kConfirmed) return C.ok;
  if (s == kProbable) return C.gold;
  if (s == kWeak) return C.muted;
  return C.blue;
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final Color c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: a(c, 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: a(c, 0.6))),
      child: Text(status, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}

class LtrText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  const LtrText(this.text, {super.key, this.style, this.maxLines});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: double.infinity,
        child: Text(text, textAlign: TextAlign.left, maxLines: maxLines, overflow: maxLines == null ? null : TextOverflow.ellipsis, style: style),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          Icon(icon, size: 60, color: a(C.blue, 0.7)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.text)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.5)),
          if (action != null) ...<Widget>[
            const SizedBox(height: 18),
            SizedBox(width: 280, child: NeonButton(label: action!, icon: Icons.folder_open, onTap: onAction)),
          ],
        ]),
      ),
    );
  }
}

class SearchBox extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchBox({super.key, required this.hint, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(color: C.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: C.muted),
        prefixIcon: const Icon(Icons.search, color: C.blue),
        filled: true,
        fillColor: a(C.card, 0.9),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: a(C.blue, 0.3))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.blue, width: 1.5)),
      ),
    );
  }
}

class ChipsRow extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  const ChipsRow({super.key, required this.options, required this.selected, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (BuildContext c, int i) => const SizedBox(width: 8),
        itemBuilder: (BuildContext c, int i) {
          final String o = options[i];
          final bool sel = o == selected;
          return ChoiceChip(
            label: Text(o, style: TextStyle(color: sel ? C.blue : C.muted, fontWeight: FontWeight.w700, fontSize: 13)),
            selected: sel,
            showCheckmark: false,
            selectedColor: a(C.blue, 0.22),
            backgroundColor: a(C.card, 0.9),
            side: BorderSide(color: sel ? C.blue : a(C.blue, 0.2)),
            onSelected: (bool v) => onSelect(o),
          );
        },
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  const PageHeader({super.key, required this.title, required this.subtitle, required this.icon, this.color = C.blue});
  @override
  Widget build(BuildContext context) {
    return Row(children: <Widget>[
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: a(color, 0.14), borderRadius: BorderRadius.circular(14), border: Border.all(color: a(color, 0.4))),
        child: Icon(icon, color: color),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: C.text)),
          Text(subtitle, style: const TextStyle(fontSize: 12.5, color: C.muted)),
        ]),
      ),
    ]);
  }
}
