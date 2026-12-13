const String kConfirmed = 'مؤكد';
const String kProbable = 'محتمل';
const String kWeak = 'ضعيف';
const String kUnknown = 'غير معروف';

String statusFor(int c) {
  if (c >= 85) return kConfirmed;
  if (c >= 60) return kProbable;
  return kWeak;
}

String prettyClass(String d) {
  if (d.startsWith('L') && d.endsWith(';')) {
    return d.substring(1, d.length - 1).replaceAll('/', '.');
  }
  return d;
}

String smaliPath(String d) {
  if (d.startsWith('L') && d.endsWith(';')) {
    return '${d.substring(1, d.length - 1)}.smali';
  }
  return d;
}

String shortClass(String d) {
  final p = prettyClass(d);
  final i = p.lastIndexOf('.');
  return i >= 0 ? p.substring(i + 1) : p;
}

String fmtN(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String fmtSize(int b) {
  if (b < 1024) return '$b B';
  if (b < 1048576) return '${(b / 1024).toStringAsFixed(1)} KB';
  if (b < 1073741824) return '${(b / 1048576).toStringAsFixed(1)} MB';
  return '${(b / 1073741824).toStringAsFixed(2)} GB';
}

/// موقع الدالة داخل ملف DEX لإعادة توليد كود Smali عند الطلب.
class Locator {
  final int src;
  final int methodId;
  final int access;
  final int codeOff;
  const Locator(this.src, this.methodId, this.access, this.codeOff);
}

class Finding {
  final String kind; // purchase | subscription
  final String method;
  final String cls;
  final String file;
  final String type;
  final String evidence;
  final int confidence;
  final String status;
  final Locator loc;
  final List<String> marks;
  const Finding({
    required this.kind,
    required this.method,
    required this.cls,
    required this.file,
    required this.type,
    required this.evidence,
    required this.confidence,
    required this.status,
    required this.loc,
    required this.marks,
  });
}

class ClassInfo {
  final String name;
  final String superName;
  final int src;
  final int methods;
  final int fields;
  final int flagged;
  const ClassInfo(this.name, this.superName, this.src, this.methods, this.fields, this.flagged);
}

class MethodInfo {
  final String cls;
  final String name;
  final String proto;
  final int src;
  final int methodId;
  final int access;
  final int codeOff;
  final int size;
  final bool flagged;
  const MethodInfo(this.cls, this.name, this.proto, this.src, this.methodId, this.access, this.codeOff, this.size, this.flagged);
  String get display => '$name$proto';
  Locator get loc => Locator(src, methodId, access, codeOff);
}

class CountryEvidence {
  final String cls;
  final String method;
  final String evidence;
  final String file;
  final Locator loc;
  final List<String> marks;
  const CountryEvidence(this.cls, this.method, this.evidence, this.file, this.loc, this.marks);
}

class CountryHit {
  final String code;
  final String name;
  final String currency;
  String status;
  int total = 0;
  final List<CountryEvidence> evidences = <CountryEvidence>[];
  CountryHit({required this.code, required this.name, required this.currency, required this.status});
}

class DexStat {
  final String label;
  final int strings;
  final int types;
  final int methods;
  final int classes;
  final int size;
  final bool ok;
  final String? error;
  const DexStat({
    required this.label,
    required this.strings,
    required this.types,
    required this.methods,
    required this.classes,
    required this.size,
    required this.ok,
    this.error,
  });
}

class AnalysisResult {
  final String path;
  final String name;
  final String kind;
  final int size;
  final int entryCount;
  final int nativeLibs;
  final int assetCount;
  final int elapsedMs;
  final List<String> srcLabels;
  final List<List<String>> srcChains;
  final List<DexStat> dexStats;
  final List<Finding> findings;
  final List<ClassInfo> classes;
  final List<MethodInfo> methods;
  final bool methodsTruncated;
  final bool classesTruncated;
  final int totalMethods;
  final int totalClasses;
  final int totalStrings;
  final List<CountryHit> countries;
  final List<String> permissions;

  const AnalysisResult({
    required this.path,
    required this.name,
    required this.kind,
    required this.size,
    required this.entryCount,
    required this.nativeLibs,
    required this.assetCount,
    required this.elapsedMs,
    required this.srcLabels,
    required this.srcChains,
    required this.dexStats,
    required this.findings,
    required this.classes,
    required this.methods,
    required this.methodsTruncated,
    required this.classesTruncated,
    required this.totalMethods,
    required this.totalClasses,
    required this.totalStrings,
    required this.countries,
    required this.permissions,
  });

  int get dexTotal => dexStats.length;
  int get dexOk => dexStats.where((d) => d.ok).length;
  double get completion => dexTotal == 0 ? 0 : dexOk / dexTotal;
  int count(String kind) => findings.where((f) => f.kind == kind).length;
  int get knownCountries => countries.where((c) => c.code != '??').length;
}
