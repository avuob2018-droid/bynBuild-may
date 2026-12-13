import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'analysis/analyzer.dart';
import 'models.dart';
import 'state.dart';
import 'theme.dart';

void _toast(BuildContext context, String m) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}

// ───────────────────────── صفحة تفاصيل التحليل (Smali) ─────────────────────────

class SmaliPage extends StatefulWidget {
  final String title;
  final String cls;
  final String file;
  final String method;
  final String evidence;
  final String? status;
  final int? confidence;
  final Locator loc;
  final List<String> marks;
  const SmaliPage({
    super.key,
    required this.title,
    required this.cls,
    required this.file,
    required this.method,
    required this.evidence,
    required this.status,
    required this.confidence,
    required this.loc,
    required this.marks,
  });

  @override
  State<SmaliPage> createState() => _SmaliPageState();
}

class _SmaliPageState extends State<SmaliPage> {
  Future<String>? _future;
  String? _text;

  @override
  void initState() {
    super.initState();
    final AnalysisResult? r = app.result;
    if (r != null) {
      _future = loadSmali(r.path, r.srcChains[widget.loc.src], widget.loc).then((String s) {
        if (mounted) setState(() => _text = s);
        return s;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'تفاصيل التحليل',
      actions: <Widget>[
        IconButton(
          tooltip: 'نسخ الكود',
          icon: const Icon(Icons.copy, color: C.blue),
          onPressed: _text == null
              ? null
              : () async {
                  await Clipboard.setData(ClipboardData(text: _text!));
                  if (context.mounted) _toast(context, 'تم نسخ كود Smali');
                },
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 230),
            child: Glass(
              padding: const EdgeInsets.all(14),
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Row(children: <Widget>[
                    Expanded(child: Text(widget.title, style: const TextStyle(color: C.text, fontWeight: FontWeight.w900, fontSize: 16))),
                    if (widget.status != null) StatusChip(widget.status!),
                  ]),
                  const SizedBox(height: 8),
                  _kv('الدالة', widget.method, C.gold),
                  _kv('الكلاس', prettyClass(widget.cls), C.text),
                  _kv('الملف', widget.file, C.muted),
                  if (widget.evidence.isNotEmpty) _kvRtl('الدليل', widget.evidence),
                  if (widget.confidence != null) _kvRtl('الثقة', '${widget.confidence}%'),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: a(Colors.black, 0.35),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: a(C.blue, 0.25)),
              ),
              clipBehavior: Clip.antiAlias,
              child: _future == null
                  ? const EmptyState(icon: Icons.code_off, title: 'لا يوجد تحليل', message: 'اختر ملفاً أولاً.')
                  : FutureBuilder<String>(
                      future: _future,
                      builder: (BuildContext context, AsyncSnapshot<String> snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return const Center(
                            child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                              CircularProgressIndicator(color: C.blue),
                              SizedBox(height: 12),
                              Text('جارٍ تفكيك الدالة إلى Smali…', style: TextStyle(color: C.muted)),
                            ]),
                          );
                        }
                        if (snap.hasError) {
                          return EmptyState(
                            icon: Icons.error_outline,
                            title: 'تعذّر عرض الكود',
                            message: 'قد يكون الملف الأصلي حُذف من الذاكرة المؤقتة. أعد اختياره وحلّله مجدداً.\n${snap.error}',
                          );
                        }
                        return _SmaliView(text: snap.data ?? '', marks: widget.marks);
                      },
                    ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _kv(String k, String v, Color c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        SizedBox(width: 56, child: Text(k, style: const TextStyle(color: C.muted, fontSize: 12))),
        Expanded(child: LtrText(v, style: TextStyle(color: c, fontSize: 12, fontFamily: 'monospace'))),
      ]),
    );
  }

  Widget _kvRtl(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        SizedBox(width: 56, child: Text(k, style: const TextStyle(color: C.muted, fontSize: 12))),
        Expanded(child: Text(v, style: const TextStyle(color: C.blue, fontSize: 12.5, height: 1.35))),
      ]),
    );
  }
}

class _SmaliView extends StatelessWidget {
  final String text;
  final List<String> marks;
  const _SmaliView({required this.text, required this.marks});

  static const TextStyle _base = TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.45, color: C.text);

  TextSpan _span(String line) {
    final String t = line.trimLeft();
    if (t.isEmpty) return const TextSpan(text: ' ', style: _base);
    if (t.startsWith('#')) return TextSpan(text: line, style: _base.copyWith(color: C.muted, fontStyle: FontStyle.italic));
    if (t.startsWith('.')) return TextSpan(text: line, style: _base.copyWith(color: const Color(0xFFB794F6)));
    if (t.startsWith(':')) return TextSpan(text: line, style: _base.copyWith(color: const Color(0xFFFFA94D)));
    final String indent = line.substring(0, line.length - t.length);
    final int sp = t.indexOf(' ');
    final String op = sp < 0 ? t : t.substring(0, sp);
    final String rest = sp < 0 ? '' : t.substring(sp);
    Color oc = C.text;
    Color rc = const Color(0xFFB8C7E0);
    if (op.startsWith('invoke')) {
      oc = C.blue;
    } else if (op.startsWith('const-string')) {
      oc = C.gold;
      rc = const Color(0xFF7CE38B);
    } else if (op.startsWith('return') || op == 'throw') {
      oc = C.bad;
    } else if (op.startsWith('if-') || op.startsWith('goto') || op.contains('switch')) {
      oc = const Color(0xFFFFA94D);
    } else if (op == 'new-instance' || op == 'check-cast' || op == 'const-class') {
      oc = C.ok;
    } else if (op.startsWith('sget') || op.startsWith('sput') || op.startsWith('iget') || op.startsWith('iput')) {
      oc = const Color(0xFF5EEAD4);
    }
    return TextSpan(children: <TextSpan>[
      TextSpan(text: indent, style: _base),
      TextSpan(text: op, style: _base.copyWith(color: oc, fontWeight: FontWeight.w800)),
      TextSpan(text: rest, style: _base.copyWith(color: rc)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> lines = text.split('\n');
    final List<String> ml = marks.map((String m) => m.toLowerCase()).toList();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scrollbar(
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: lines.length,
          itemBuilder: (BuildContext context, int i) {
            final String line = lines[i];
            bool hit = false;
            if (ml.isNotEmpty) {
              final String low = line.toLowerCase();
              for (final String m in ml) {
                if (m.isNotEmpty && low.contains(m)) {
                  hit = true;
                  break;
                }
              }
            }
            return Container(
              decoration: BoxDecoration(
                color: hit ? a(C.gold, 0.16) : null,
                border: Border(left: BorderSide(color: hit ? C.gold : Colors.transparent, width: 3)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                SizedBox(width: 34, child: Text('${i + 1}', style: _base.copyWith(color: a(C.muted, 0.6), fontSize: 11))),
                Expanded(child: Text.rich(_span(line))),
              ]),
            );
          },
        ),
      ),
    );
  }
}

// ───────────────────────── تحليل APK ─────────────────────────

class ApkPage extends StatelessWidget {
  const ApkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'تحليل APK',
      child: ListenableBuilder(
        listenable: app,
        builder: (BuildContext context, Widget? _) {
          final AnalysisResult? r = app.result;
          if (r == null) {
            return EmptyState(
              icon: Icons.upload_file,
              title: 'لا يوجد ملف محلَّل',
              message: 'اختر ملف APK أو XAPK أو APKS لعرض تفاصيله.',
              action: '📦 اختر ملفاً',
              onAction: app.pickAndAnalyze,
            );
          }
          final bool billingPerm = r.permissions.any((String p) => p.contains('vending.BILLING'));
          Widget kv(String k, String v) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: <Widget>[
                  Text(k, style: const TextStyle(color: C.muted)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(v, textAlign: TextAlign.end, style: const TextStyle(color: C.text, fontWeight: FontWeight.w700))),
                ]),
              );
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: <Widget>[
            Glass(
              child: Column(children: <Widget>[
                LtrText(r.name, style: const TextStyle(color: C.text, fontWeight: FontWeight.w900, fontSize: 15)),
                const SizedBox(height: 8),
                kv('النوع', r.kind),
                kv('الحجم', fmtSize(r.size)),
                kv('عدد العناصر داخل الأرشيف', fmtN(r.entryCount)),
                kv('مكتبات native (.so)', fmtN(r.nativeLibs)),
                kv('ملفات assets', fmtN(r.assetCount)),
                kv('إجمالي النصوص', fmtN(r.totalStrings)),
                kv('مدة التحليل', '${(r.elapsedMs / 1000).toStringAsFixed(1)} ثانية'),
                kv('اكتمال التحليل', '${(r.completion * 100).round()}% (${r.dexOk}/${r.dexTotal} ملف DEX)'),
              ]),
            ),
            const SizedBox(height: 14),
            const Text('ملفات DEX', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.text)),
            const SizedBox(height: 8),
            for (final DexStat d in r.dexStats)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Glass(
                  glow: d.ok ? C.blue : C.bad,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                    Row(children: <Widget>[
                      Expanded(child: LtrText(d.label, style: const TextStyle(color: C.gold, fontWeight: FontWeight.w800))),
                      Icon(d.ok ? Icons.check_circle : Icons.error, color: d.ok ? C.ok : C.bad, size: 20),
                    ]),
                    const SizedBox(height: 6),
                    Text('${fmtN(d.classes)} كلاس • ${fmtN(d.methods)} دالة • ${fmtN(d.strings)} نص • ${fmtSize(d.size)}',
                        style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    if (d.error != null) Text(d.error!, style: const TextStyle(color: C.bad, fontSize: 12)),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            const Text('الصلاحيات المرتبطة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.text)),
            const SizedBox(height: 4),
            Text(billingPerm ? 'صلاحية الفوترة (com.android.vending.BILLING) موجودة في المانيفست.' : 'لم تُرصد صلاحية الفوترة في المانيفست.',
                style: TextStyle(color: billingPerm ? C.gold : C.muted, fontSize: 12.5)),
            const SizedBox(height: 8),
            if (r.permissions.isEmpty)
              const Text('لم يمكن استخراج صلاحيات من المانيفست.', style: TextStyle(color: C.muted))
            else
              Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                for (final String p in r.permissions)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: a(p.contains('BILLING') ? C.gold : C.blue, 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: a(p.contains('BILLING') ? C.gold : C.blue, 0.4)),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(p.replaceFirst('android.permission.', ''), style: const TextStyle(fontSize: 11.5, color: C.text)),
                    ),
                  ),
              ]),
          ]);
        },
      ),
    );
  }
}

// ───────────────────────── التقارير ─────────────────────────

String buildReportText(AnalysisResult r) {
  final StringBuffer b = StringBuffer();
  b.writeln('PURCHASE SCANNER X — تقرير التحليل');
  b.writeln('=' * 40);
  b.writeln('الملف: ${r.name}');
  b.writeln('النوع: ${r.kind} | الحجم: ${fmtSize(r.size)}');
  b.writeln('ملفات DEX: ${r.dexTotal} | الكلاسات: ${r.totalClasses} | الدوال: ${r.totalMethods}');
  b.writeln('اكتمال التحليل: ${(r.completion * 100).round()}%');
  b.writeln('مؤشرات الشراء: ${r.count('purchase')} | مؤشرات الاشتراك: ${r.count('subscription')} | الدول: ${r.knownCountries}');
  b.writeln('');
  void section(String title, String kind) {
    final List<Finding> l = r.findings.where((Finding f) => f.kind == kind).toList();
    b.writeln('## $title (${l.length})');
    for (final Finding f in l.take(300)) {
      b.writeln('- [${f.status} ${f.confidence}%] ${f.type}');
      b.writeln('  الدالة: ${f.method}');
      b.writeln('  الكلاس: ${prettyClass(f.cls)}');
      b.writeln('  الملف: ${f.file}');
      b.writeln('  الدليل: ${f.evidence}');
    }
    if (l.length > 300) b.writeln('  … و ${l.length - 300} نتيجة أخرى (راجع تقرير JSON)');
    b.writeln('');
  }

  section('الشراء', 'purchase');
  section('الاشتراكات', 'subscription');
  b.writeln('## الدول (${r.countries.length})');
  for (final CountryHit c in r.countries) {
    b.writeln('- [${c.status}] ${c.name} (${c.code}) عملة: ${c.currency} — ${c.total} دليل');
  }
  b.writeln('');
  b.writeln('## الصلاحيات المرتبطة');
  for (final String p in r.permissions) {
    b.writeln('- $p');
  }
  b.writeln('');
  b.writeln('ملاحظة: التحليل ساكن (Static)؛ الكود المشفّر أو المحمّل ديناميكياً أو المتحقق منه من الخادم لا يظهر هنا.');
  return b.toString();
}

String buildReportJson(AnalysisResult r) {
  Map<String, Object?> f2m(Finding f) => <String, Object?>{
        'kind': f.kind,
        'type': f.type,
        'method': f.method,
        'class': prettyClass(f.cls),
        'file': f.file,
        'evidence': f.evidence,
        'confidence': f.confidence,
        'status': f.status,
      };
  final Map<String, Object?> m = <String, Object?>{
    'app': 'PURCHASE SCANNER X',
    'file': r.name,
    'type': r.kind,
    'size': r.size,
    'dexFiles': r.dexStats
        .map((DexStat d) => <String, Object?>{'label': d.label, 'classes': d.classes, 'methods': d.methods, 'strings': d.strings, 'ok': d.ok, 'error': d.error})
        .toList(),
    'totals': <String, Object?>{'classes': r.totalClasses, 'methods': r.totalMethods, 'strings': r.totalStrings, 'completion': r.completion},
    'purchases': r.findings.where((Finding f) => f.kind == 'purchase').map(f2m).toList(),
    'subscriptions': r.findings.where((Finding f) => f.kind == 'subscription').map(f2m).toList(),
    'countries': r.countries
        .map((CountryHit c) => <String, Object?>{
              'code': c.code,
              'name': c.name,
              'currency': c.currency,
              'status': c.status,
              'evidenceCount': c.total,
              'evidences': c.evidences.map((CountryEvidence e) => <String, Object?>{'class': prettyClass(e.cls), 'method': e.method, 'evidence': e.evidence}).toList(),
            })
        .toList(),
    'permissions': r.permissions,
  };
  return const JsonEncoder.withIndent('  ').convert(m);
}

class ReportPage extends StatelessWidget {
  const ReportPage({super.key});

  Future<void> _save(BuildContext context, String name, String content) async {
    try {
      final String? p = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ التقرير',
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if (context.mounted) _toast(context, p == null ? 'تم إلغاء الحفظ' : 'تم حفظ التقرير');
    } catch (e) {
      if (context.mounted) _toast(context, 'تعذّر الحفظ: $e');
    }
  }

  Future<void> _copy(BuildContext context, String content, String msg) async {
    await Clipboard.setData(ClipboardData(text: content));
    if (context.mounted) _toast(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'التقارير',
      child: ListenableBuilder(
        listenable: app,
        builder: (BuildContext context, Widget? _) {
          final AnalysisResult? r = app.result;
          if (r == null) {
            return EmptyState(
              icon: Icons.assessment_outlined,
              title: 'لا يوجد تقرير',
              message: 'حلّل ملفاً أولاً ليتم إنشاء تقرير حقيقي.',
              action: '📦 اختر ملفاً',
              onAction: app.pickAndAnalyze,
            );
          }
          final String text = buildReportText(r);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: <Widget>[
            NeonButton(label: 'نسخ التقرير النصي', icon: Icons.copy, onTap: () => _copy(context, text, 'تم نسخ التقرير')),
            const SizedBox(height: 10),
            NeonButton(label: 'نسخ التقرير JSON', icon: Icons.data_object, gold: true, onTap: () => _copy(context, buildReportJson(r), 'تم نسخ تقرير JSON')),
            const SizedBox(height: 10),
            Row(children: <Widget>[
              Expanded(child: NeonButton(label: 'حفظ .txt', icon: Icons.save_alt, onTap: () => _save(context, 'purchase_scanner_report.txt', text))),
              const SizedBox(width: 10),
              Expanded(child: NeonButton(label: 'حفظ .json', icon: Icons.save_alt, gold: true, onTap: () => _save(context, 'purchase_scanner_report.json', buildReportJson(r)))),
            ]),
            const SizedBox(height: 16),
            const Text('معاينة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.text)),
            const SizedBox(height: 8),
            Glass(
              child: SelectableText(text.length > 6000 ? '${text.substring(0, 6000)}\n…' : text, style: const TextStyle(color: C.text, fontSize: 12.5, height: 1.5)),
            ),
          ]);
        },
      ),
    );
  }
}
