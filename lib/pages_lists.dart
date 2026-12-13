import 'package:flutter/material.dart';

import 'analysis/countries.dart';
import 'models.dart';
import 'pages_detail.dart';
import 'state.dart';
import 'theme.dart';

void _open(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (BuildContext _) => page));
}

Widget _needFile(String title) {
  return EmptyState(
    icon: Icons.upload_file,
    title: title,
    message: 'لم يتم تحليل أي ملف بعد. اختر ملف APK أو XAPK أو APKS لعرض النتائج الحقيقية.',
    action: '📦 اختر ملفاً',
    onAction: app.pickAndAnalyze,
  );
}

// ───────────────────────── الشراء / الاشتراكات ─────────────────────────

class FindingsPage extends StatefulWidget {
  final String kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  const FindingsPage({super.key, required this.kind, required this.title, required this.subtitle, required this.icon, required this.accent});

  @override
  State<FindingsPage> createState() => _FindingsPageState();
}

class _FindingsPageState extends State<FindingsPage> {
  String q = '';
  String st = 'الكل';
  String ty = 'الكل';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (BuildContext context, Widget? _) {
        final AnalysisResult? r = app.result;
        if (r == null) return _needFile(widget.title);
        final List<Finding> all = r.findings.where((Finding f) => f.kind == widget.kind).toList();
        final List<String> types = <String>['الكل', ...<String>{...all.map((Finding f) => f.type)}];
        if (!types.contains(ty)) ty = 'الكل';
        final String ql = q.trim().toLowerCase();
        final List<Finding> shown = all.where((Finding f) {
          if (st != 'الكل' && f.status != st) return false;
          if (ty != 'الكل' && f.type != ty) return false;
          if (ql.isEmpty) return true;
          return f.method.toLowerCase().contains(ql) ||
              f.cls.toLowerCase().contains(ql) ||
              f.type.contains(ql) ||
              f.evidence.toLowerCase().contains(ql) ||
              f.file.toLowerCase().contains(ql);
        }).toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: <Widget>[
            PageHeader(title: widget.title, subtitle: '${widget.subtitle} • ${fmtN(all.length)} نتيجة', icon: widget.icon, color: widget.accent),
            const SizedBox(height: 12),
            SearchBox(hint: 'بحث فوري في الدوال والكلاسات والأدلة…', onChanged: (String v) => setState(() => q = v)),
            const SizedBox(height: 10),
            ChipsRow(options: const <String>['الكل', kConfirmed, kProbable, kWeak], selected: st, onSelect: (String v) => setState(() => st = v)),
            if (types.length > 2) ...<Widget>[
              const SizedBox(height: 8),
              ChipsRow(options: types, selected: ty, onSelect: (String v) => setState(() => ty = v)),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: shown.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: all.isEmpty ? 'لا توجد مؤشرات' : 'لا نتائج مطابقة',
                      message: all.isEmpty
                          ? 'لم يُعثر على أي مؤشر من هذا النوع في الملف المحلَّل. هذا لا يثبت غيابه تماماً: الكود المشفّر أو المحمّل ديناميكياً لا يظهر في التحليل الساكن.'
                          : 'جرّب تغيير البحث أو الفلاتر.')
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: shown.length,
                      separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext c, int i) => FindingTile(f: shown[i]),
                    ),
            ),
          ]),
        );
      },
    );
  }
}

class FindingTile extends StatelessWidget {
  final Finding f;
  const FindingTile({super.key, required this.f});

  @override
  Widget build(BuildContext context) {
    final Color sc = statusColor(f.status);
    Widget row(String k, Widget v) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            SizedBox(width: 64, child: Text(k, style: const TextStyle(color: C.muted, fontSize: 12))),
            Expanded(child: v),
          ]),
        );
    return Glass(
      glow: sc,
      onTap: () => _open(
          context,
          SmaliPage(
            title: f.type,
            cls: f.cls,
            file: f.file,
            method: f.method,
            evidence: f.evidence,
            status: f.status,
            confidence: f.confidence,
            loc: f.loc,
            marks: f.marks,
          )),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Row(children: <Widget>[
          Expanded(child: Text(f.type, style: const TextStyle(color: C.text, fontWeight: FontWeight.w900, fontSize: 15))),
          StatusChip(f.status),
        ]),
        const SizedBox(height: 6),
        row('الدالة', LtrText(f.method, maxLines: 2, style: const TextStyle(color: C.gold, fontSize: 12.5, fontFamily: 'monospace'))),
        row('الكلاس', LtrText(prettyClass(f.cls), maxLines: 2, style: const TextStyle(color: C.text, fontSize: 12.5))),
        row('الملف', LtrText(f.file, maxLines: 2, style: const TextStyle(color: C.muted, fontSize: 11.5))),
        row('الدليل', Text(f.evidence, style: const TextStyle(color: C.blue, fontSize: 12.5, height: 1.35))),
        const SizedBox(height: 10),
        Row(children: <Widget>[
          const Text('الثقة', style: TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: f.confidence / 100, minHeight: 7, color: sc, backgroundColor: a(sc, 0.15)),
            ),
          ),
          const SizedBox(width: 8),
          Text('${f.confidence}%', style: TextStyle(color: sc, fontWeight: FontWeight.w900)),
        ]),
      ]),
    );
  }
}

// ───────────────────────── الدول ─────────────────────────

class CountriesPage extends StatefulWidget {
  const CountriesPage({super.key});
  @override
  State<CountriesPage> createState() => _CountriesPageState();
}

class _CountriesPageState extends State<CountriesPage> {
  String q = '';
  String st = 'الكل';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (BuildContext context, Widget? _) {
        final AnalysisResult? r = app.result;
        if (r == null) return _needFile('كاشف الدول');
        final List<CountryHit> all = r.countries;
        int n(String s) => all.where((CountryHit c) => c.status == s).length;
        final String ql = q.trim().toLowerCase();
        final List<CountryHit> shown = all.where((CountryHit c) {
          if (st != 'الكل' && c.status != st) return false;
          if (ql.isEmpty) return true;
          return c.name.contains(ql) || c.code.toLowerCase().contains(ql) || c.currency.toLowerCase().contains(ql);
        }).toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: <Widget>[
            PageHeader(
                title: 'كاشف الدول',
                subtitle: 'مؤكد ${n(kConfirmed)} • محتمل ${n(kProbable)} • غير معروف ${n(kUnknown)}',
                icon: Icons.public,
                color: C.gold),
            const SizedBox(height: 12),
            SearchBox(hint: 'ابحث باسم الدولة أو الرمز أو العملة…', onChanged: (String v) => setState(() => q = v)),
            const SizedBox(height: 10),
            ChipsRow(options: const <String>['الكل', kConfirmed, kProbable, kUnknown], selected: st, onSelect: (String v) => setState(() => st = v)),
            const SizedBox(height: 10),
            Expanded(
              child: shown.isEmpty
                  ? EmptyState(
                      icon: Icons.public_off,
                      title: all.isEmpty ? 'لم يُعثر على مؤشرات دول' : 'لا نتائج مطابقة',
                      message: all.isEmpty
                          ? 'لا توجد في الكود رموز دول أو عملات مرتبطة بفحص جغرافي. التحقق من الدولة قد يتم من الخادم ولا يظهر هنا.'
                          : 'جرّب تغيير البحث أو الفلتر.')
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: shown.length,
                      separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext c, int i) => _countryTile(context, shown[i]),
                    ),
            ),
          ]),
        );
      },
    );
  }

  Widget _countryTile(BuildContext context, CountryHit c) {
    final Color sc = statusColor(c.status);
    return Glass(
      glow: sc,
      onTap: () => _showEvidence(context, c),
      child: Row(children: <Widget>[
        Text(flagEmoji(c.code), style: const TextStyle(fontSize: 34)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(c.name, style: const TextStyle(color: C.text, fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 2),
            Text(c.code == '??' ? 'بدون رمز دولة ثابت' : 'الرمز ${c.code} • العملة ${c.currency}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            Text('عدد الأدلة: ${fmtN(c.total)}', style: const TextStyle(color: C.blue, fontSize: 12)),
          ]),
        ),
        StatusChip(c.status),
      ]),
    );
  }

  void _showEvidence(BuildContext context, CountryHit c) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.bg2,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (BuildContext ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            minChildSize: 0.4,
            builder: (BuildContext _, ScrollController sc) {
              return ListView(controller: sc, padding: const EdgeInsets.all(16), children: <Widget>[
                Row(children: <Widget>[
                  Text(flagEmoji(c.code), style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(c.name, style: const TextStyle(color: C.text, fontWeight: FontWeight.w900, fontSize: 19))),
                  StatusChip(c.status),
                ]),
                const SizedBox(height: 6),
                Text(
                  c.status == kConfirmed
                      ? 'مؤكد: رمز الدولة موجود مع استدعاء فحص جغرافي ومقارنة داخل نفس الدالة.'
                      : c.status == kProbable
                          ? 'محتمل: يوجد مؤشر (رمز أو عملة) لكن دون إثبات كامل لقيد جغرافي.'
                          : 'غير معروف: فحص جغرافي موجود لكن لا يمكن تحديد الدولة من الكود.',
                  style: const TextStyle(color: C.muted, height: 1.4),
                ),
                const SizedBox(height: 12),
                for (final CountryEvidence e in c.evidences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Glass(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _open(
                            context,
                            SmaliPage(
                                title: 'دليل: ${c.name}',
                                cls: e.cls,
                                file: e.file,
                                method: e.method,
                                evidence: e.evidence,
                                status: c.status,
                                confidence: null,
                                loc: e.loc,
                                marks: e.marks));
                      },
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        Text(e.evidence, style: const TextStyle(color: C.blue, height: 1.35)),
                        const SizedBox(height: 4),
                        LtrText(prettyClass(e.cls), maxLines: 1, style: const TextStyle(color: C.text, fontSize: 12)),
                        LtrText(e.method, maxLines: 1, style: const TextStyle(color: C.gold, fontSize: 12, fontFamily: 'monospace')),
                      ]),
                    ),
                  ),
                if (c.total > c.evidences.length)
                  Text('عُرض ${c.evidences.length} من أصل ${fmtN(c.total)} دليلاً.', style: const TextStyle(color: C.muted, fontSize: 12)),
              ]);
            },
          ),
        );
      },
    );
  }
}

// ───────────────────────── الدوال ─────────────────────────

class MethodsPage extends StatefulWidget {
  const MethodsPage({super.key});
  @override
  State<MethodsPage> createState() => _MethodsPageState();
}

class _MethodsPageState extends State<MethodsPage> {
  String q = '';
  bool onlyFlagged = false;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'الدوال',
      child: ListenableBuilder(
        listenable: app,
        builder: (BuildContext context, Widget? _) {
          final AnalysisResult? r = app.result;
          if (r == null) return _needFile('الدوال');
          final String ql = q.trim().toLowerCase();
          final List<MethodInfo> shown = r.methods.where((MethodInfo m) {
            if (onlyFlagged && !m.flagged) return false;
            if (ql.isEmpty) return true;
            return m.name.toLowerCase().contains(ql) || m.cls.toLowerCase().contains(ql);
          }).toList();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(children: <Widget>[
              SearchBox(hint: 'بحث فوري باسم الدالة أو الكلاس…', onChanged: (String v) => setState(() => q = v)),
              const SizedBox(height: 10),
              ChipsRow(
                  options: const <String>['كل الدوال', 'ذات مؤشرات فقط'],
                  selected: onlyFlagged ? 'ذات مؤشرات فقط' : 'كل الدوال',
                  onSelect: (String v) => setState(() => onlyFlagged = v == 'ذات مؤشرات فقط')),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                    'عُرضت ${fmtN(shown.length)} من ${fmtN(r.totalMethods)} دالة${r.methodsTruncated ? ' (الفهرس محدود بـ 150,000 دالة)' : ''}',
                    style: const TextStyle(color: C.muted, fontSize: 12)),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(icon: Icons.search_off, title: 'لا نتائج', message: 'لا توجد دوال مطابقة.')
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: shown.length,
                        itemBuilder: (BuildContext c, int i) => _MethodTile(m: shown[i], r: r),
                      ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final MethodInfo m;
  final AnalysisResult r;
  const _MethodTile({required this.m, required this.r});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Glass(
        glow: m.flagged ? C.gold : C.blue,
        padding: const EdgeInsets.all(12),
        onTap: () => _open(
            context,
            SmaliPage(
              title: 'تفاصيل الدالة',
              cls: m.cls,
              file: '${r.srcLabels[m.src]} › ${smaliPath(m.cls)}',
              method: m.display,
              evidence: m.flagged ? 'تحتوي على مؤشرات شراء/اشتراك/دول' : '',
              status: null,
              confidence: null,
              loc: m.loc,
              marks: const <String>[],
            )),
        child: Row(children: <Widget>[
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              LtrText(m.display, maxLines: 2, style: TextStyle(color: m.flagged ? C.gold : C.text, fontSize: 12.5, fontFamily: 'monospace')),
              const SizedBox(height: 3),
              LtrText(prettyClass(m.cls), maxLines: 1, style: const TextStyle(color: C.muted, fontSize: 11.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(m.codeOff == 0 ? '—' : '${m.size}\nوحدة', textAlign: TextAlign.center, style: const TextStyle(color: C.blue, fontSize: 11)),
        ]),
      ),
    );
  }
}

// ───────────────────────── الكلاسات ─────────────────────────

class ClassesPage extends StatefulWidget {
  const ClassesPage({super.key});
  @override
  State<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends State<ClassesPage> {
  String q = '';
  bool onlyFlagged = false;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'الكلاسات',
      child: ListenableBuilder(
        listenable: app,
        builder: (BuildContext context, Widget? _) {
          final AnalysisResult? r = app.result;
          if (r == null) return _needFile('الكلاسات');
          final String ql = q.trim().toLowerCase();
          final List<ClassInfo> shown = r.classes.where((ClassInfo c) {
            if (onlyFlagged && c.flagged == 0) return false;
            if (ql.isEmpty) return true;
            return c.name.toLowerCase().contains(ql);
          }).toList();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(children: <Widget>[
              SearchBox(hint: 'بحث فوري باسم الكلاس…', onChanged: (String v) => setState(() => q = v)),
              const SizedBox(height: 10),
              ChipsRow(
                  options: const <String>['كل الكلاسات', 'ذات مؤشرات فقط'],
                  selected: onlyFlagged ? 'ذات مؤشرات فقط' : 'كل الكلاسات',
                  onSelect: (String v) => setState(() => onlyFlagged = v == 'ذات مؤشرات فقط')),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text('عُرض ${fmtN(shown.length)} من ${fmtN(r.totalClasses)} كلاس${r.classesTruncated ? ' (الفهرس محدود بـ 80,000)' : ''}',
                    style: const TextStyle(color: C.muted, fontSize: 12)),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(icon: Icons.search_off, title: 'لا نتائج', message: 'لا توجد كلاسات مطابقة.')
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: shown.length,
                        itemBuilder: (BuildContext c, int i) {
                          final ClassInfo ci = shown[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Glass(
                              glow: ci.flagged > 0 ? C.gold : C.blue,
                              padding: const EdgeInsets.all(12),
                              onTap: () => _open(context, ClassMethodsPage(cls: ci)),
                              child: Row(children: <Widget>[
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                                    LtrText(prettyClass(ci.name), maxLines: 2, style: TextStyle(color: ci.flagged > 0 ? C.gold : C.text, fontSize: 12.5)),
                                    const SizedBox(height: 3),
                                    Text('${ci.methods} دالة • ${ci.fields} حقل${ci.flagged > 0 ? ' • ${ci.flagged} مؤشر' : ''}',
                                        style: const TextStyle(color: C.muted, fontSize: 11.5)),
                                  ]),
                                ),
                                const Icon(Icons.chevron_left, color: C.muted),
                              ]),
                            ),
                          );
                        },
                      ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

class ClassMethodsPage extends StatelessWidget {
  final ClassInfo cls;
  const ClassMethodsPage({super.key, required this.cls});

  @override
  Widget build(BuildContext context) {
    final AnalysisResult? r = app.result;
    final List<MethodInfo> ms = r == null ? <MethodInfo>[] : r.methods.where((MethodInfo m) => m.cls == cls.name && m.src == cls.src).toList();
    return AppPage(
      title: shortClass(cls.name),
      child: r == null
          ? _needFile('الكلاس')
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: <Widget>[
              Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  LtrText(prettyClass(cls.name), style: const TextStyle(color: C.text, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  if (cls.superName.isNotEmpty) LtrText('extends ${prettyClass(cls.superName)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  LtrText(r.srcLabels[cls.src], style: const TextStyle(color: C.muted, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 12),
              if (ms.isEmpty) const Text('لا توجد دوال مفهرسة لهذا الكلاس.', style: TextStyle(color: C.muted)),
              for (final MethodInfo m in ms) _MethodTile(m: m, r: r),
            ]),
    );
  }
}
