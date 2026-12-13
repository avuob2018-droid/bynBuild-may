import 'dart:convert';
import 'dart:typed_data';

// صيغ تعليمات Dalvik
const int _f10x = 0, _f12x = 1, _f11n = 2, _f11x = 3, _f10t = 4, _f20t = 5, _f22x = 6;
const int _f21t = 7, _f21s = 8, _f21h = 9, _f21c = 10, _f23x = 11, _f22b = 12, _f22t = 13;
const int _f22s = 14, _f22c = 15, _f30t = 16, _f32x = 17, _f31i = 18, _f31t = 19, _f31c = 20;
const int _f35c = 21, _f3rc = 22, _f51l = 23, _f45cc = 24, _f4rcc = 25;
const List<int> _fmtLen = <int>[1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 5, 4, 4];

final Uint8List _fmt = Uint8List(256);
final Uint8List _refKind = Uint8List(256); // 1 نص، 2 نوع، 3 حقل، 4 دالة
final List<String> _names = List<String>.filled(256, '.unused');
bool _inited = false;

void _d(int op, String name, int fmt) {
  _names[op] = name;
  _fmt[op] = fmt;
}

void _dr(int start, List<String> names, int fmt) {
  for (int i = 0; i < names.length; i++) {
    _d(start + i, names[i], fmt);
  }
}

void _initTables() {
  if (_inited) return;
  _inited = true;
  _d(0x00, 'nop', _f10x);
  _d(0x01, 'move', _f12x);
  _d(0x02, 'move/from16', _f22x);
  _d(0x03, 'move/16', _f32x);
  _d(0x04, 'move-wide', _f12x);
  _d(0x05, 'move-wide/from16', _f22x);
  _d(0x06, 'move-wide/16', _f32x);
  _d(0x07, 'move-object', _f12x);
  _d(0x08, 'move-object/from16', _f22x);
  _d(0x09, 'move-object/16', _f32x);
  _dr(0x0a, <String>['move-result', 'move-result-wide', 'move-result-object', 'move-exception'], _f11x);
  _d(0x0e, 'return-void', _f10x);
  _dr(0x0f, <String>['return', 'return-wide', 'return-object'], _f11x);
  _d(0x12, 'const/4', _f11n);
  _d(0x13, 'const/16', _f21s);
  _d(0x14, 'const', _f31i);
  _d(0x15, 'const/high16', _f21h);
  _d(0x16, 'const-wide/16', _f21s);
  _d(0x17, 'const-wide/32', _f31i);
  _d(0x18, 'const-wide', _f51l);
  _d(0x19, 'const-wide/high16', _f21h);
  _d(0x1a, 'const-string', _f21c);
  _d(0x1b, 'const-string/jumbo', _f31c);
  _d(0x1c, 'const-class', _f21c);
  _d(0x1d, 'monitor-enter', _f11x);
  _d(0x1e, 'monitor-exit', _f11x);
  _d(0x1f, 'check-cast', _f21c);
  _d(0x20, 'instance-of', _f22c);
  _d(0x21, 'array-length', _f12x);
  _d(0x22, 'new-instance', _f21c);
  _d(0x23, 'new-array', _f22c);
  _d(0x24, 'filled-new-array', _f35c);
  _d(0x25, 'filled-new-array/range', _f3rc);
  _d(0x26, 'fill-array-data', _f31t);
  _d(0x27, 'throw', _f11x);
  _d(0x28, 'goto', _f10t);
  _d(0x29, 'goto/16', _f20t);
  _d(0x2a, 'goto/32', _f30t);
  _d(0x2b, 'packed-switch', _f31t);
  _d(0x2c, 'sparse-switch', _f31t);
  _dr(0x2d, <String>['cmpl-float', 'cmpg-float', 'cmpl-double', 'cmpg-double', 'cmp-long'], _f23x);
  _dr(0x32, <String>['if-eq', 'if-ne', 'if-lt', 'if-ge', 'if-gt', 'if-le'], _f22t);
  _dr(0x38, <String>['if-eqz', 'if-nez', 'if-ltz', 'if-gez', 'if-gtz', 'if-lez'], _f21t);
  _dr(0x44, <String>[
    'aget', 'aget-wide', 'aget-object', 'aget-boolean', 'aget-byte', 'aget-char', 'aget-short',
    'aput', 'aput-wide', 'aput-object', 'aput-boolean', 'aput-byte', 'aput-char', 'aput-short'
  ], _f23x);
  _dr(0x52, <String>[
    'iget', 'iget-wide', 'iget-object', 'iget-boolean', 'iget-byte', 'iget-char', 'iget-short',
    'iput', 'iput-wide', 'iput-object', 'iput-boolean', 'iput-byte', 'iput-char', 'iput-short'
  ], _f22c);
  _dr(0x60, <String>[
    'sget', 'sget-wide', 'sget-object', 'sget-boolean', 'sget-byte', 'sget-char', 'sget-short',
    'sput', 'sput-wide', 'sput-object', 'sput-boolean', 'sput-byte', 'sput-char', 'sput-short'
  ], _f21c);
  _dr(0x6e, <String>['invoke-virtual', 'invoke-super', 'invoke-direct', 'invoke-static', 'invoke-interface'], _f35c);
  _dr(0x74, <String>[
    'invoke-virtual/range', 'invoke-super/range', 'invoke-direct/range', 'invoke-static/range', 'invoke-interface/range'
  ], _f3rc);
  _dr(0x7b, <String>[
    'neg-int', 'not-int', 'neg-long', 'not-long', 'neg-float', 'neg-double', 'int-to-long', 'int-to-float',
    'int-to-double', 'long-to-int', 'long-to-float', 'long-to-double', 'float-to-int', 'float-to-long',
    'float-to-double', 'double-to-int', 'double-to-long', 'double-to-float', 'int-to-byte', 'int-to-char',
    'int-to-short'
  ], _f12x);
  final List<String> ib = <String>['add', 'sub', 'mul', 'div', 'rem', 'and', 'or', 'xor', 'shl', 'shr', 'ushr'];
  final List<String> fb = <String>['add', 'sub', 'mul', 'div', 'rem'];
  final List<String> all = <String>[
    ...ib.map((String e) => '$e-int'),
    ...ib.map((String e) => '$e-long'),
    ...fb.map((String e) => '$e-float'),
    ...fb.map((String e) => '$e-double'),
  ];
  _dr(0x90, all, _f23x);
  _dr(0xb0, all.map((String e) => '$e/2addr').toList(), _f12x);
  _dr(0xd0, <String>[
    'add-int/lit16', 'rsub-int', 'mul-int/lit16', 'div-int/lit16', 'rem-int/lit16', 'and-int/lit16',
    'or-int/lit16', 'xor-int/lit16'
  ], _f22s);
  _dr(0xd8, <String>[
    'add-int/lit8', 'rsub-int/lit8', 'mul-int/lit8', 'div-int/lit8', 'rem-int/lit8', 'and-int/lit8',
    'or-int/lit8', 'xor-int/lit8', 'shl-int/lit8', 'shr-int/lit8', 'ushr-int/lit8'
  ], _f22b);
  _d(0xfa, 'invoke-polymorphic', _f45cc);
  _d(0xfb, 'invoke-polymorphic/range', _f4rcc);
  _d(0xfc, 'invoke-custom', _f35c);
  _d(0xfd, 'invoke-custom/range', _f3rc);
  _d(0xfe, 'const-method-handle', _f21c);
  _d(0xff, 'const-method-type', _f21c);

  _refKind[0x1a] = 1;
  _refKind[0x1b] = 1;
  for (final int o in <int>[0x1c, 0x1f, 0x20, 0x22, 0x23, 0x24, 0x25]) {
    _refKind[o] = 2;
  }
  for (int o = 0x52; o <= 0x6d; o++) {
    _refKind[o] = 3;
  }
  for (int o = 0x6e; o <= 0x72; o++) {
    _refKind[o] = 4;
  }
  for (int o = 0x74; o <= 0x78; o++) {
    _refKind[o] = 4;
  }
  _refKind[0xfa] = 4;
  _refKind[0xfb] = 4;
}

class MethodDef {
  final int id;
  final int access;
  final int codeOff;
  const MethodDef(this.id, this.access, this.codeOff);
}

class ClassData {
  final int fieldCount;
  final List<MethodDef> methods;
  const ClassData(this.fieldCount, this.methods);
}

String accessFlags(int a) {
  final StringBuffer sb = StringBuffer();
  void f(int m, String n) {
    if ((a & m) != 0) sb.write('$n ');
  }

  f(0x1, 'public');
  f(0x2, 'private');
  f(0x4, 'protected');
  f(0x8, 'static');
  f(0x10, 'final');
  f(0x20, 'synchronized');
  f(0x40, 'bridge');
  f(0x80, 'varargs');
  f(0x100, 'native');
  f(0x400, 'abstract');
  f(0x800, 'strictfp');
  f(0x1000, 'synthetic');
  f(0x10000, 'constructor');
  return sb.toString();
}

String _esc(String s) {
  final String t = s.length > 300 ? '${s.substring(0, 300)}…' : s;
  return t
      .replaceAll('\\', '\\\\')
      .replaceAll('"', '\\"')
      .replaceAll('\n', '\\n')
      .replaceAll('\r', '\\r')
      .replaceAll('\t', '\\t');
}

class DexFile {
  final Uint8List bytes;
  late final ByteData bd;
  late final int stringCount, typeCount, protoCount, fieldCount, methodCount, classCount;
  late final int stringOff, typeOff, protoOff, fieldOff, methodOff, classOff;
  late final List<String?> _str;
  int _p = 0;

  DexFile(this.bytes) {
    _initTables();
    if (bytes.length < 0x70 || bytes[0] != 0x64 || bytes[1] != 0x65 || bytes[2] != 0x78 || bytes[3] != 0x0a) {
      throw const FormatException('ترويسة DEX غير صالحة');
    }
    bd = ByteData.sublistView(bytes);
    stringCount = u32(0x38);
    stringOff = u32(0x3c);
    typeCount = u32(0x40);
    typeOff = u32(0x44);
    protoCount = u32(0x48);
    protoOff = u32(0x4c);
    fieldCount = u32(0x50);
    fieldOff = u32(0x54);
    methodCount = u32(0x58);
    methodOff = u32(0x5c);
    classCount = u32(0x60);
    classOff = u32(0x64);
    final int n = bytes.length;
    if (stringOff + stringCount * 4 > n ||
        typeOff + typeCount * 4 > n ||
        protoOff + protoCount * 12 > n ||
        fieldOff + fieldCount * 8 > n ||
        methodOff + methodCount * 8 > n ||
        classOff + classCount * 32 > n) {
      throw const FormatException('جداول DEX تتجاوز حجم الملف (ملف تالف أو غير مدعوم)');
    }
    _str = List<String?>.filled(stringCount, null);
  }

  int u32(int o) => bd.getUint32(o, Endian.little);
  int u16(int o) => bd.getUint16(o, Endian.little);
  int get classDefCount => classCount;

  int strLen(int i) {
    int p = u32(stringOff + i * 4);
    int r = 0, s = 0;
    while (p < bytes.length) {
      final int b = bytes[p++];
      r |= (b & 0x7f) << s;
      if ((b & 0x80) == 0) break;
      s += 7;
    }
    return r;
  }

  String str(int i) {
    final String? c = _str[i];
    if (c != null) return c;
    int p = u32(stringOff + i * 4);
    while (p < bytes.length) {
      final int b = bytes[p++];
      if ((b & 0x80) == 0) break;
    }
    int e = p;
    while (e < bytes.length && bytes[e] != 0) {
      e++;
    }
    final String r = utf8.decode(Uint8List.sublistView(bytes, p, e), allowMalformed: true);
    _str[i] = r;
    return r;
  }

  String typeName(int i) => str(u32(typeOff + i * 4));
  int methodClassIdx(int i) => u16(methodOff + i * 8);
  String methodClassName(int i) => typeName(methodClassIdx(i));
  String methodName(int i) => str(u32(methodOff + i * 8 + 4));

  String protoSig(int p) {
    final int o = protoOff + p * 12;
    final String ret = typeName(u32(o + 4));
    final int po = u32(o + 8);
    final StringBuffer sb = StringBuffer('(');
    if (po != 0) {
      final int n = u32(po);
      for (int k = 0; k < n; k++) {
        sb.write(typeName(u16(po + 4 + k * 2)));
      }
    }
    sb.write(')');
    sb.write(ret);
    return sb.toString();
  }

  String protoOfMethod(int i) => protoSig(u16(methodOff + i * 8 + 2));
  String methodRef(int i) => '${methodClassName(i)}->${methodName(i)}${protoOfMethod(i)}';

  String fieldRef(int i) {
    final int o = fieldOff + i * 8;
    return '${typeName(u16(o))}->${str(u32(o + 4))}:${typeName(u16(o + 2))}';
  }

  String classNameAt(int defIdx) => typeName(u32(classOff + defIdx * 32));

  String superNameAt(int defIdx) {
    final int s = u32(classOff + defIdx * 32 + 8);
    if (s == 0xffffffff || s >= typeCount) return '';
    return typeName(s);
  }

  int _uleb() {
    int r = 0, s = 0;
    while (true) {
      final int b = bytes[_p++];
      r |= (b & 0x7f) << s;
      if ((b & 0x80) == 0) break;
      s += 7;
    }
    return r;
  }

  ClassData? classDataAt(int defIdx) {
    final int off = u32(classOff + defIdx * 32 + 24);
    if (off == 0 || off >= bytes.length) return null;
    _p = off;
    final int sf = _uleb(), inf = _uleb(), dm = _uleb(), vm = _uleb();
    for (int i = 0; i < sf + inf; i++) {
      _uleb();
      _uleb();
    }
    final List<MethodDef> ms = <MethodDef>[];
    for (int g = 0; g < 2; g++) {
      int id = 0;
      final int n = g == 0 ? dm : vm;
      for (int i = 0; i < n; i++) {
        id += _uleb();
        final int acc = _uleb();
        final int co = _uleb();
        ms.add(MethodDef(id, acc, co));
      }
    }
    return ClassData(sf + inf, ms);
  }

  int _payloadLen(int base, int pc, int u) {
    if (u == 0x0100) return u16(base + (pc + 1) * 2) * 2 + 4;
    if (u == 0x0200) return u16(base + (pc + 1) * 2) * 4 + 2;
    if (u == 0x0300) {
      final int w = u16(base + (pc + 1) * 2);
      final int n = u32(base + (pc + 2) * 2);
      return (n * w + 1) ~/ 2 + 4;
    }
    return 1;
  }

  /// مسح سريع لمراجع (نص/نوع/حقل/دالة) داخل جسم دالة بدون توليد نص.
  void scan(int codeOff, void Function(int kind, int idx) onRef) {
    final int size = u32(codeOff + 12);
    final int base = codeOff + 16;
    if (base + size * 2 > bytes.length) return;
    int pc = 0;
    while (pc < size) {
      final int u = u16(base + pc * 2);
      final int op = u & 0xff;
      if (op == 0 && u != 0) {
        pc += _payloadLen(base, pc, u);
        continue;
      }
      final int len = _fmtLen[_fmt[op]];
      if (pc + len > size) break;
      final int k = _refKind[op];
      if (k != 0) {
        final int idx = op == 0x1b ? u32(base + (pc + 1) * 2) : u16(base + (pc + 1) * 2);
        onRef(k, idx);
      }
      pc += len;
    }
  }

  String _refText(int op, int idx) {
    try {
      switch (_refKind[op]) {
        case 1:
          return '"${_esc(str(idx))}"';
        case 2:
          return typeName(idx);
        case 3:
          return fieldRef(idx);
        case 4:
          return methodRef(idx);
        default:
          if (op == 0xfc || op == 0xfd) return 'call_site@$idx';
          if (op == 0xfe) return 'method_handle@$idx';
          return 'proto@$idx';
      }
    } catch (_) {
      return '#$idx';
    }
  }

  String _insn(int base, int pc, int u, int regs, int ins, Set<int> labels) {
    final int op = u & 0xff;
    final String name = _names[op];
    final int f = _fmt[op];
    final int pStart = regs - ins;
    String r(int n) => n >= pStart ? 'p${n - pStart}' : 'v$n';
    int w(int k) => u16(base + (pc + k) * 2);
    int sw(int k) {
      final int v = w(k);
      return v >= 0x8000 ? v - 0x10000 : v;
    }

    int w32(int k) => bd.getInt32(base + (pc + k) * 2, Endian.little);
    int wu32(int k) => bd.getUint32(base + (pc + k) * 2, Endian.little);
    String lab(int off) {
      final int t = pc + off;
      labels.add(t);
      return ':L${t.toRadixString(16)}';
    }

    String lit(int v) => v < 0 ? '-0x${(-v).toRadixString(16)}' : '0x${v.toRadixString(16)}';
    String ref(int idx) => _refText(op, idx);

    switch (f) {
      case _f10x:
        return name;
      case _f12x:
        return '$name ${r((u >> 8) & 0xf)}, ${r(u >> 12)}';
      case _f11n:
        {
          final int v = u >> 12;
          return '$name ${r((u >> 8) & 0xf)}, ${lit(v >= 8 ? v - 16 : v)}';
        }
      case _f11x:
        return '$name ${r(u >> 8)}';
      case _f10t:
        {
          final int o = u >> 8;
          return '$name ${lab(o >= 128 ? o - 256 : o)}';
        }
      case _f20t:
        return '$name ${lab(sw(1))}';
      case _f22x:
        return '$name ${r(u >> 8)}, ${r(w(1))}';
      case _f21t:
        return '$name ${r(u >> 8)}, ${lab(sw(1))}';
      case _f21s:
        return '$name ${r(u >> 8)}, ${lit(sw(1))}';
      case _f21h:
        return '$name ${r(u >> 8)}, ${lit(op == 0x19 ? sw(1) << 48 : sw(1) << 16)}';
      case _f21c:
        return '$name ${r(u >> 8)}, ${ref(w(1))}';
      case _f23x:
        {
          final int x = w(1);
          return '$name ${r(u >> 8)}, ${r(x & 0xff)}, ${r(x >> 8)}';
        }
      case _f22b:
        {
          final int x = w(1);
          final int c = x >> 8;
          return '$name ${r(u >> 8)}, ${r(x & 0xff)}, ${lit(c >= 128 ? c - 256 : c)}';
        }
      case _f22t:
        return '$name ${r((u >> 8) & 0xf)}, ${r(u >> 12)}, ${lab(sw(1))}';
      case _f22s:
        return '$name ${r((u >> 8) & 0xf)}, ${r(u >> 12)}, ${lit(sw(1))}';
      case _f22c:
        return '$name ${r((u >> 8) & 0xf)}, ${r(u >> 12)}, ${ref(w(1))}';
      case _f30t:
        return '$name ${lab(w32(1))}';
      case _f32x:
        return '$name ${r(w(1))}, ${r(w(2))}';
      case _f31i:
        return '$name ${r(u >> 8)}, ${lit(w32(1))}';
      case _f31t:
        return '$name ${r(u >> 8)}, ${lab(w32(1))}';
      case _f31c:
        return '$name ${r(u >> 8)}, ${ref(wu32(1))}';
      case _f35c:
      case _f45cc:
        {
          final int cnt = u >> 12;
          final int x = w(2);
          final List<int> regsList = <int>[x & 0xf, (x >> 4) & 0xf, (x >> 8) & 0xf, (x >> 12) & 0xf, (u >> 8) & 0xf];
          final List<String> rs = <String>[];
          for (int i = 0; i < cnt && i < 5; i++) {
            rs.add(r(regsList[i]));
          }
          final String extra = f == _f45cc ? ', proto@${w(3)}' : '';
          return '$name {${rs.join(', ')}}, ${ref(w(1))}$extra';
        }
      case _f3rc:
      case _f4rcc:
        {
          final int cnt = u >> 8;
          final int first = w(2);
          final String span = cnt > 0 ? '{${r(first)} .. ${r(first + cnt - 1)}}' : '{}';
          final String extra = f == _f4rcc ? ', proto@${w(3)}' : '';
          return '$name $span, ${ref(w(1))}$extra';
        }
      case _f51l:
        return '$name ${r(u >> 8)}, ${lit(bd.getInt64(base + (pc + 1) * 2, Endian.little))}';
      default:
        return name;
    }
  }

  String smaliMethod(int methodId, int access, int codeOff) {
    final StringBuffer sb = StringBuffer();
    sb.writeln('# الكلاس: ${methodClassName(methodId)}');
    sb.writeln('.method ${accessFlags(access)}${methodName(methodId)}${protoOfMethod(methodId)}');
    if (codeOff == 0 || codeOff + 16 > bytes.length) {
      sb.writeln('    # لا يوجد جسم للدالة (abstract / native)');
      sb.writeln('.end method');
      return sb.toString();
    }
    final int regs = u16(codeOff);
    final int ins = u16(codeOff + 2);
    final int size = u32(codeOff + 12);
    final int base = codeOff + 16;
    sb.writeln('    .registers $regs');
    final Set<int> labels = <int>{};
    final List<int> pcs = <int>[];
    final List<String> texts = <String>[];
    int pc = 0;
    bool truncated = false;
    String? failure;
    try {
      while (pc < size) {
        if (pcs.length >= 5000) {
          truncated = true;
          break;
        }
        final int u = u16(base + pc * 2);
        final int op = u & 0xff;
        String t;
        int len;
        if (op == 0 && u != 0) {
          len = _payloadLen(base, pc, u);
          t = '# جدول بيانات (payload) بطول $len وحدة';
        } else {
          len = _fmtLen[_fmt[op]];
          t = _insn(base, pc, u, regs, ins, labels);
        }
        pcs.add(pc);
        texts.add(t);
        pc += len < 1 ? 1 : len;
      }
    } catch (e) {
      failure = e.toString();
    }
    for (int i = 0; i < pcs.length; i++) {
      if (labels.contains(pcs[i])) sb.writeln('    :L${pcs[i].toRadixString(16)}');
      sb.writeln('    ${texts[i]}');
    }
    if (truncated) sb.writeln('    # … اقتُطع العرض عند 5000 تعليمة');
    if (failure != null) sb.writeln('    # توقف التفكيك: $failure');
    sb.writeln('.end method');
    return sb.toString();
  }
}
