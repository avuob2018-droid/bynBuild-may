import 'package:flutter/material.dart';

import 'models.dart';
import 'pages_detail.dart';
import 'pages_lists.dart';
import 'state.dart';
import 'theme.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          backgroundColor: C.bg,
          body: NeonBackground(
            child: SafeArea(
              bottom: false,
              child: IndexedStack(
                index: app.tab,
                children: const <Widget>[
                  OverviewPage(),
                  FindingsPage(
                    kind: 'purchase',
                    title: 'كاشف الشراء',
                    subtitle: 'دوال وأدلة عمليات الشراء داخل التطبيق',
                    icon: Icons.shopping_cart_outlined,
                    accent: C.blue,
                  ),
                  FindingsPage(
                    kind: 'subscription',
                    title: 'الاشتراكات',
                    subtitle: 'مؤشرات الاشتراك والفترات وعروض التجربة',
                    icon: Icons.autorenew,
                    accent: C.gold,
                  ),
                  CountriesPage(),
                  MorePage(),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: a(C.blue, 0.25)))),
            child: NavigationBar(
              selectedIndex: app.tab,
              onDestinationSelected: app.setTab,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: const <NavigationDestination>[
                NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'نظرة عامة'),
                NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'الشراء'),
                NavigationDestination(icon: Icon(Icons.autorenew), selectedIcon: Icon(Icons.autorenew), label: 'الاشتراكات'),
                NavigationDestination(icon: Icon(Icons.public), selectedIcon: Icon(Icons.public), label: 'الدول'),
                NavigationDestination(icon: Icon(Icons.apps), selectedIcon: Icon(Icons.apps), label: 'المزيد'),
              ],
            ),
          ),
        );
      },
    );
  }
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (BuildContext context, Widget? _) {
        final AnalysisResult? r = app.result;
        final double w = MediaQuery.of(context).size.width;
        final int cols = w >= 900 ? 4 : (w >= 600 ? 3 : 2);
        String v(int? n) => n == null ? '—' : fmtN(n);
        final List<Widget> cards = <Widget>[
          StatCard(icon: Icons.memory, value: v(r?.dexTotal), label: 'ملفات DEX', onTap: r == null ? null : () => _push(context, const ApkPage())),
          StatCard(icon: Icons.functions, value: v(r?.totalMethods), label: 'إجمالي الدوال', onTap: r == null ? null : () => _push(context, const MethodsPage())),
          StatCard(icon: Icons.class_outlined, value: v(r?.totalClasses), label: 'إجمالي الكلاسات', onTap: r == null ? null : () => _push(context, const ClassesPage())),
          StatCard(icon: Icons.shopping_cart_outlined, value: v(r?.count('purchase')), label: 'مؤشرات الشراء المكتشفة', color: C.blue, onTap: () => app.setTab(1)),
          StatCard(icon: Icons.autorenew, value: v(r?.count('subscription')), label: 'مؤشرات الاشتراكات', color: C.gold, onTap: () => app.setTab(2)),
          StatCard(icon: Icons.public, value: v(r?.knownCountries), label: 'دول محددة داخل التطبيق', color: C.gold, onTap: () => app.setTab(3)),
          StatCard(
              icon: Icons.task_alt,
              value: r == null ? '—' : '${(r.completion * 100).round()}%',
              label: 'اكتمال التحليل',
              color: C.ok,
              onTap: r == null ? null : () => _push(context, const ApkPage())),
          StatCard(icon: Icons.android, value: r == null ? '—' : r.kind, label: r == null ? 'نوع الملف' : fmtSize(r.size), color: C.blue),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: <Widget>[
            Row(children: <Widget>[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(colors: <Color>[C.blue, C.blueDeep]),
                  boxShadow: <BoxShadow>[BoxShadow(color: a(C.blue, 0.5), blurRadius: 18)],
                ),
                child: const Icon(Icons.radar, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  const Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text('PURCHASE SCANNER X', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: C.text)),
                  ),
                  const SizedBox(height: 2),
                  const Text('محرك تحليل المشتريات والاشتراكات', style: TextStyle(color: C.gold, fontWeight: FontWeight.w700, fontSize: 13.5)),
                ]),
              ),
            ]),
            const SizedBox(height: 22),
            NeonButton(label: '📦 اختر ملف APK أو XAPK أو APKS', busy: app.busy, onTap: app.pickAndAnalyze),
            const SizedBox(height: 14),
            if (app.busy)
              Glass(
                glow: C.gold,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Row(children: <Widget>[
                    Expanded(child: Text(app.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.text, fontWeight: FontWeight.w700))),
                    Text('${(app.progress * 100).round()}%', style: const TextStyle(color: C.gold, fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: app.progress <= 0 ? null : app.progress, minHeight: 8, color: C.gold, backgroundColor: a(C.gold, 0.15)),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(onPressed: app.cancel, child: const Text('إلغاء التحليل', style: TextStyle(color: C.bad))),
                  ),
                ]),
              ),
            if (app.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Glass(
                  glow: C.bad,
                  child: Row(children: <Widget>[
                    const Icon(Icons.error_outline, color: C.bad),
                    const SizedBox(width: 10),
                    Expanded(child: Text(app.error!, style: const TextStyle(color: C.text, height: 1.4))),
                    IconButton(onPressed: app.clearError, icon: const Icon(Icons.close, color: C.muted)),
                  ]),
                ),
              ),
            if (r != null && !app.busy)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Glass(
                  child: Row(children: <Widget>[
                    const Icon(Icons.verified, color: C.ok),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        LtrText(r.name, maxLines: 1, style: const TextStyle(color: C.text, fontWeight: FontWeight.w800)),
                        Text('${r.kind} • ${fmtSize(r.size)} • ${(r.elapsedMs / 1000).toStringAsFixed(1)} ث', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ]),
                    ),
                  ]),
                ),
              ),
            if (r == null && !app.busy && app.error == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('لم يتم تحليل أي ملف بعد. اختر ملفاً لعرض النتائج الحقيقية — لا توجد بيانات تجريبية في هذا التطبيق.',
                    textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.5)),
              ),
            const SizedBox(height: 10),
            const Text('لوحة المعلومات', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: C.text)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: cards,
            ),
          ],
        );
      },
    );
  }
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (BuildContext _) => page));
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String desc, Widget page, Color color) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(
          glow: color,
          onTap: () => _push(context, page),
          child: Row(children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: a(color, 0.14), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: C.text)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ]),
            ),
            const Icon(Icons.chevron_left, color: C.muted),
          ]),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: <Widget>[
        const PageHeader(title: 'المزيد', subtitle: 'أقسام التحليل التفصيلية والتقارير', icon: Icons.apps),
        const SizedBox(height: 18),
        tile(Icons.android, 'تحليل APK', 'معلومات الملف، ملفات DEX، الصلاحيات', const ApkPage(), C.blue),
        tile(Icons.functions, 'الدوال', 'كل الدوال المعرّفة مع بحث فوري وكود Smali', const MethodsPage(), C.blue),
        tile(Icons.class_outlined, 'الكلاسات', 'الكلاسات ودوالها ومؤشراتها', const ClassesPage(), C.gold),
        tile(Icons.assessment_outlined, 'التقارير', 'نسخ أو حفظ تقرير التحليل', const ReportPage(), C.gold),
      ],
    );
  }
}
