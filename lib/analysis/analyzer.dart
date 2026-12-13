import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';

import '../models.dart';
import 'countries.dart';
import 'dex.dart';

class _Rule {
  final String kind;
  final String prefix;
  final List<String>? names;
  final String type;
  final int conf;
  const _Rule(this.kind, this.prefix, this.names, this.type, this.conf);
}

class _Ctx {
  final String prefix;
  final List<String> names;
  final int flag;
  const _Ctx(this.prefix, this.names, this.flag);
}

const String _bc = 'Lcom/android/billingclient/api/';
const String _iab = 'Lcom/android/vending/billing/IInAppBillingService';

const List<_Rule> _rules = <_Rule>[
  _Rule('purchase', '${_bc}BillingClient;', <String>['launchBillingFlow'], 'بدء عملية شراء (Google Play Billing)', 95),
  _Rule('purchase', '${_bc}BillingClient;', <String>['queryPurchasesAsync', 'queryPurchases', 'queryPurchaseHistoryAsync', 'queryPurchaseHistory'], 'استعلام المشتريات', 85),
  _Rule('purchase', '${_bc}BillingClient;', <String>['acknowledgePurchase'], 'تأكيد شراء (Acknowledge)', 90),
  _Rule('purchase', '${_bc}BillingClient;', <String>['consumeAsync'], 'استهلاك منتج مشترى', 90),
  _Rule('purchase', '${_bc}BillingClient;', <String>['queryProductDetailsAsync', 'querySkuDetailsAsync'], 'استعلام تفاصيل المنتجات', 80),
  _Rule('purchase', '${_bc}BillingClient;', <String>['startConnection'], 'الاتصال بخدمة الفوترة', 60),
  _Rule('purchase', '${_bc}BillingFlowParams', <String>['setSkuDetails', 'setProductDetailsParamsList'], 'تهيئة معاملات الشراء', 75),
  _Rule('purchase', '${_bc}Purchase;', <String>['getPurchaseToken', 'getPurchaseState', 'getOrderId', 'getProducts', 'getSkus', 'getOriginalJson', 'getSignature', 'isAcknowledged'], 'قراءة بيانات عملية شراء', 70),
  _Rule('purchase', _iab, <String>['getBuyIntent', 'getBuyIntentToReplacePackages', 'getBuyIntentExtraParams'], 'طلب شراء (AIDL)', 95),
  _Rule('purchase', _iab, <String>['getPurchases', 'getPurchaseHistory'], 'استعلام المشتريات (AIDL)', 85),
  _Rule('purchase', _iab, <String>['consumePurchase'], 'استهلاك شراء (AIDL)', 90),
  _Rule('purchase', _iab, <String>['getSkuDetails', 'getSkuDetailsExtraParams'], 'استعلام المنتجات (AIDL)', 80),
  _Rule('purchase', _iab, <String>['isBillingSupported', 'isBillingSupportedExtraParams'], 'فحص دعم الفوترة (AIDL)', 60),
  _Rule('purchase', 'Lcom/amazon/device/iap/PurchasingService;', <String>['purchase'], 'شراء عبر Amazon IAP', 95),
  _Rule('purchase', 'Lcom/amazon/device/iap/PurchasingService;', <String>['getPurchaseUpdates', 'getProductData', 'notifyFulfillment'], 'عمليات Amazon IAP', 80),
  _Rule('purchase', 'Lcom/huawei/hms/iap/IapClient', <String>['createPurchaseIntent'], 'شراء عبر Huawei IAP', 95),
  _Rule('purchase', 'Lcom/huawei/hms/iap/IapClient', <String>['obtainOwnedPurchases', 'obtainOwnedPurchaseRecord', 'consumeOwnedPurchase', 'obtainProductInfo'], 'عمليات Huawei IAP', 80),
  _Rule('purchase', 'Lcom/revenuecat/purchases/Purchases', <String>['purchase', 'purchasePackage', 'purchaseProduct', 'restorePurchases', 'getOfferings'], 'شراء/استعادة عبر RevenueCat', 80),
  _Rule('purchase', 'Lcom/samsung/android/sdk/iap/', null, 'عمليات Samsung IAP', 70),
  _Rule('subscription', r'Lcom/android/billingclient/api/ProductDetails$SubscriptionOfferDetails;', null, 'قراءة عروض الاشتراك', 90),
  _Rule('subscription', r'Lcom/android/billingclient/api/ProductDetails$PricingPhase', null, 'قراءة مراحل تسعير الاشتراك', 85),
  _Rule('subscription', r'Lcom/android/billingclient/api/BillingFlowParams$SubscriptionUpdateParams', null, 'تغيير/ترقية اشتراك', 90),
  _Rule('subscription', r'Lcom/android/billingclient/api/BillingFlowParams$ProductDetailsParams$Builder;', <String>['setOfferToken'], 'اختيار عرض اشتراك (Offer Token)', 90),
  _Rule('subscription', '${_bc}BillingClient;', <String>['launchPriceChangeConfirmationFlow'], 'تأكيد تغيير سعر اشتراك', 80),
  _Rule('subscription', '${_bc}SkuDetails;', <String>['getSubscriptionPeriod', 'getFreeTrialPeriod', 'getIntroductoryPrice', 'getIntroductoryPricePeriod', 'getIntroductoryPriceCycles'], 'فترة/تجربة اشتراك (SKU)', 85),
];

// أعلام السياق: 1 فوترة، 2 فحص جغرافي، 4 عملة، 8 مقارنة، 16 مكتبة شراء
const List<_Ctx> _ctx = <_Ctx>[
  _Ctx('Landroid/telephony/TelephonyManager;', <String>['getSimCountryIso', 'getNetworkCountryIso'], 2),
  _Ctx('Ljava/util/Locale;', <String>['getCountry', 'getISO3Country'], 2),
  _Ctx('Landroid/location/Geocoder;', <String>['getFromLocation'], 2),
  _Ctx('Ljava/util/Currency;', <String>['getInstance', 'getCurrencyCode', 'getSymbol'], 4),
  _Ctx('Lcom/android/billingclient/api/SkuDetails;', <String>['getPriceCurrencyCode', 'getOriginalPriceCurrencyCode'], 4),
  _Ctx(r'Lcom/android/billingclient/api/ProductDetails$OneTimePurchaseOfferDetails;', <String>['getPriceCurrencyCode'], 4),
  _Ctx(r'Lcom/android/billingclient/api/ProductDetails$PricingPhase;', <String>['getPriceCurrencyCode'], 4),
  _Ctx('Ljava/lang/String;', <String>['equals', 'equalsIgnoreCase'], 8),
  _Ctx('Ljava/util/List;', <String>['contains'], 8),
  _Ctx('Ljava/util/Set;', <String>['contains'], 8),
  _Ctx('Ljava/util/Collection;', <String>['contains'], 8),
  _Ctx('Ljava/util/ArrayList;', <String>['contains'], 8),
  _Ctx('Ljava/util/HashSet;', <String>['contains'], 8),
  _Ctx('Ljava/util/Arrays;', <String>['asList'], 8),
];

const List<String> _libRoots = <String>[
  'Lcom/android/billingclient/',
  'Lcom/android/vending/billing/',
  'Lcom/amazon/device/iap/',
  'Lcom/huawei/hms/iap/',
  'Lcom/revenuecat/',
  'Lcom/samsung/android/sdk/iap/',
];

const List<String> _purchaseNames = <String>[
  'handlePurchase', 'processPurchase', 'verifyPurchase', 'isPurchased', 'restorePurchases', 'onPurchaseComplete'
];
const List<String> _subNames = <String>[
  'isSubscribed', 'hasActiveSubscription', 'checkSubscription', 'handleSubscription', 'isPremiumUser'
];

final RegExp _periodRe = RegExp(r'^P(\d+[YMWD])+$');
final RegExp _periodPart = RegExp(r'(\d+)([YMWD])');
final RegExp _dexRe = RegExp(r'^classes\d*\.dex$');

String periodAr(String p) {
  final List<String> parts = <String>[];
  for (final RegExpMatch m in _periodPart.allMatches(p)) {
    final String n = m.group(1) ?? '';
    final String u = m.group(2) ?? '';
    String w = u;
    if (u == 'Y') w = 'سنة';
    if (u == 'M') w = 'شهر';
    if (u == 'W') w = 'أسبوع';
    if (u == 'D') w = 'يوم';
    parts.add('$n $w');
  }
  return parts.join(' و ');
}

int _classifyString(String s) {
  if (s == 'subs') return 1;
  if (s == 'inapp') return 2;
  if (s.length <= 12 && _periodRe.hasMatch(s)) return 3;
  if (s.length == 2 && countryByCode.containsKey(s)) return 5;
  if (s.length == 3 && countryByCurrency.containsKey(s)) return 6;
  if (s.length <= 48) {
    final String l = s.toLowerCase();
    if (l.contains('subscription') || l.contains('free_trial') || l.contains('trial_period') || l.contains('introductory')) {
      return 4;
    }
  }
  return 0;
}

bool _isLib(String cd) {
  for (final String r in _libRoots) {
    if (cd.startsWith(r)) return true;
  }
  return false;
}

Uint8List _bytesOf(ArchiveFile f) {
  final dynamic c = f.content;
  if (c is Uint8List) return c;
  return Uint8List.fromList((c as List<dynamic>).cast<int>());
}

/// نقطة دخول الـ Isolate.
void analyzeMain(List<Object> args) {
  final SendPort port = args[0] as SendPort;
  final String path = args[1] as String;
  final String name = args[2] as String;
  try {
    final Analyzer a = Analyzer(path, name, (double p, String m) {
      port.send(<String, Object>{'p': p, 'm': m});
    });
    final AnalysisResult res = a.run();
    port.send(<String, Object>{'done': res});
  } catch (e) {
    String m = e.toString();
    if (m.startsWith('Exception: ')) m = m.substring(11);
    port.send(<String, Object>{'err': m});
  }
}

Uint8List loadDexBytes(String path, List<String> chain) {
  Archive archive = ZipDecoder().decodeBuffer(InputFileStream(path));
  for (int i = 0; i < chain.length; i++) {
    final String want = chain[i];
    ArchiveFile? found;
    for (final ArchiveFile x in archive.files) {
      if (x.isFile && x.name == want) {
        found = x;
        break;
      }
    }
    if (found == null) throw Exception('تعذّر العثور على $want داخل الملف');
    final Uint8List b = _bytesOf(found);
    if (i == chain.length - 1) return b;
    archive = ZipDecoder().decodeBytes(b);
  }
  throw Exception('مسار DEX غير صالح');
}

String smaliOnDemand(String path, List<String> chain, int methodId, int access, int codeOff) {
  final DexFile df = DexFile(loadDexBytes(path, chain));
  return df.smaliMethod(methodId, access, codeOff);
}

Future<String> loadSmali(String path, List<String> chain, Locator loc) {
  final int id = loc.methodId;
  final int acc = loc.access;
  final int co = loc.codeOff;
  return Isolate.run<String>(() => smaliOnDemand(path, chain, id, acc, co));
}

class Analyzer {
  final String path;
  final String name;
  final void Function(double, String) onProgress;
  Analyzer(this.path, this.name, this.onProgress);

  static const int _maxFindings = 8000;
  static const int _maxMethods = 150000;
  static const int _maxClasses = 80000;

  final List<String> srcLabels = <String>[];
  final List<List<String>> srcChains = <List<String>>[];
  final List<Finding> findings = <Finding>[];
  final List<ClassInfo> classes = <ClassInfo>[];
  final List<MethodInfo> methods = <MethodInfo>[];
  final Map<String, CountryHit> countries = <String, CountryHit>{};
  CountryHit? unknownHit;
  final List<DexStat> dexStats = <DexStat>[];
  final Set<String> permissions = <String>{};
  int totalMethods = 0, totalClasses = 0, totalStrings = 0;
  int entryCount = 0, nativeLibs = 0, assetCount = 0;
  bool methodsTruncated = false, classesTruncated = false;

  double _base = 0, _span = 0;

  // حالة مسح الدالة الحالية
  late DexFile _df;
  late Uint8List _scat;
  late Uint8List _mflag;
  late Int16List _mrule;
  int _nStr = 0, _nM = 0;
  int _fl = 0;
  bool _hasSubs = false, _hasInapp = false;
  final Set<int> _hitMethods = <int>{};
  final List<String> _periods = <String>[];
  final List<String> _kws = <String>[];
  final List<String> _codes = <String>[];
  final List<String> _curs = <String>[];
  int _added = 0;

  void _p(double v, String m) => onProgress(v > 0.99 ? 0.99 : v, m);

  AnalysisResult run() {
    final Stopwatch sw = Stopwatch()..start();
    final int size = File(path).lengthSync();
    _p(0.02, 'فتح الملف…');
    Archive archive;
    try {
      archive = ZipDecoder().decodeBuffer(InputFileStream(path));
    } catch (_) {
      throw Exception('الملف ليس أرشيف APK/ZIP صالحاً');
    }
    final String lower = name.toLowerCase();
    String kind = 'APK';
    if (lower.endsWith('.xapk')) kind = 'XAPK';
    if (lower.endsWith('.apks')) kind = 'APKS';
    if (lower.endsWith('.apkm')) kind = 'APKM';

    final List<ArchiveFile> files = archive.files.where((ArchiveFile f) => f.isFile).toList();
    entryCount = files.length;
    final List<ArchiveFile> topDex = <ArchiveFile>[];
    final List<ArchiveFile> nested = <ArchiveFile>[];
    for (final ArchiveFile f in files) {
      final String n = f.name;
      if (n.startsWith('lib/') && n.endsWith('.so')) {
        nativeLibs++;
      } else if (n.startsWith('assets/')) {
        assetCount++;
      }
      if (n == 'AndroidManifest.xml') _manifest(_bytesOf(f));
      if (_dexRe.hasMatch(n)) {
        topDex.add(f);
      } else if (n.toLowerCase().endsWith('.apk')) {
        nested.add(f);
      }
    }
    topDex.sort((ArchiveFile a, ArchiveFile b) {
      if (a.name.length != b.name.length) return a.name.length - b.name.length;
      return a.name.compareTo(b.name);
    });

    final double units = (topDex.length + nested.length * 2).toDouble();
    final double unit = units == 0 ? 1 : 0.95 / units;
    double done = 0;
    for (final ArchiveFile f in topDex) {
      _base = 0.03 + done * unit;
      _span = unit;
      _p(_base, 'تحليل ${f.name}…');
      _analyzeDex(f.name, <String>[f.name], _bytesOf(f));
      done += 1;
    }
    for (final ArchiveFile f in nested) {
      _base = 0.03 + done * unit;
      _p(_base, 'فتح ${f.name}…');
      Archive inner;
      try {
        inner = ZipDecoder().decodeBytes(_bytesOf(f));
      } catch (_) {
        done += 2;
        continue;
      }
      final List<ArchiveFile> innerFiles = inner.files.where((ArchiveFile x) => x.isFile).toList();
      entryCount += innerFiles.length;
      final List<ArchiveFile> innerDex = <ArchiveFile>[];
      for (final ArchiveFile x in innerFiles) {
        if (x.name.startsWith('lib/') && x.name.endsWith('.so')) nativeLibs++;
        if (x.name == 'AndroidManifest.xml') _manifest(_bytesOf(x));
        if (_dexRe.hasMatch(x.name)) innerDex.add(x);
      }
      final double each = innerDex.isEmpty ? 0 : (unit * 2) / innerDex.length;
      for (int i = 0; i < innerDex.length; i++) {
        _base = 0.03 + done * unit + i * each;
        _span = each;
        _p(_base, 'تحليل ${f.name} › ${innerDex[i].name}…');
        _analyzeDex('${f.name} › ${innerDex[i].name}', <String>[f.name, innerDex[i].name], _bytesOf(innerDex[i]));
      }
      done += 2;
    }
    if (dexStats.isEmpty) {
      throw Exception('لا يحتوي الملف على أي ملف DEX (classes.dex)');
    }

    findings.sort((Finding a, Finding b) => b.confidence.compareTo(a.confidence));
    final List<CountryHit> cl = countries.values.toList();
    int rank(String s) => s == kConfirmed ? 2 : (s == kProbable ? 1 : 0);
    cl.sort((CountryHit a, CountryHit b) {
      final int r = rank(b.status).compareTo(rank(a.status));
      return r != 0 ? r : a.name.compareTo(b.name);
    });
    if (unknownHit != null) cl.add(unknownHit!);
    final List<String> perms = permissions.toList()..sort();
    sw.stop();
    _p(0.99, 'اكتمل التحليل');
    return AnalysisResult(
      path: path,
      name: name,
      kind: kind,
      size: size,
      entryCount: entryCount,
      nativeLibs: nativeLibs,
      assetCount: assetCount,
      elapsedMs: sw.elapsedMilliseconds,
      srcLabels: srcLabels,
      srcChains: srcChains,
      dexStats: dexStats,
      findings: findings,
      classes: classes,
      methods: methods,
      methodsTruncated: methodsTruncated,
      classesTruncated: classesTruncated,
      totalMethods: totalMethods,
      totalClasses: totalClasses,
      totalStrings: totalStrings,
      countries: cl,
      permissions: perms,
    );
  }

  void _manifest(Uint8List b) {
    final RegExp re = RegExp(r'[A-Za-z0-9_.]*\.permission\.[A-Z0-9_]+|com\.android\.vending\.[A-Z_]+');
    final String latin = String.fromCharCodes(b);
    for (final RegExpMatch m in re.allMatches(latin)) {
      permissions.add(m.group(0)!);
    }
    final int n = b.length ~/ 2;
    final List<int> units = List<int>.filled(n, 0);
    for (int i = 0; i < n; i++) {
      units[i] = b[i * 2] | (b[i * 2 + 1] << 8);
    }
    final String wide = String.fromCharCodes(units);
    for (final RegExpMatch m in re.allMatches(wide)) {
      permissions.add(m.group(0)!);
    }
  }

  void _add(String kind, String mdisp, String cd, String file, String type, String ev, int conf, Locator loc, List<String> marks) {
    if (findings.length >= _maxFindings) return;
    final int c = conf > 99 ? 99 : conf;
    findings.add(Finding(
      kind: kind,
      method: mdisp,
      cls: cd,
      file: file,
      type: type,
      evidence: ev,
      confidence: c,
      status: statusFor(c),
      loc: loc,
      marks: marks,
    ));
    _added++;
  }

  int _rank(String s) => s == kConfirmed ? 2 : (s == kProbable ? 1 : 0);

  void _addCountry(String code, String status, CountryEvidence ev) {
    final Country? c = countryByCode[code];
    if (c == null) return;
    final CountryHit hit = countries.putIfAbsent(
        code, () => CountryHit(code: code, name: c.name, currency: c.currency, status: status));
    if (_rank(status) > _rank(hit.status)) hit.status = status;
    hit.total++;
    if (hit.evidences.length < 30) hit.evidences.add(ev);
  }

  void _onRef(int kind, int idx) {
    if (kind == 4) {
      if (idx < _nM) {
        final int r = _mrule[idx];
        if (r >= 0) _hitMethods.add(idx);
        _fl |= _mflag[idx];
      }
    } else if (kind == 1) {
      if (idx < _nStr) {
        final int c = _scat[idx];
        if (c == 0) return;
        if (c == 1) {
          _hasSubs = true;
        } else if (c == 2) {
          _hasInapp = true;
        } else {
          final String s = _df.str(idx);
          if (c == 3) {
            if (!_periods.contains(s)) _periods.add(s);
          } else if (c == 4) {
            if (!_kws.contains(s)) _kws.add(s);
          } else if (c == 5) {
            if (!_codes.contains(s)) _codes.add(s);
          } else if (c == 6) {
            if (!_curs.contains(s)) _curs.add(s);
          }
        }
      }
    }
  }

  void _analyzeDex(String label, List<String> chain, Uint8List bytes) {
    final int src = srcLabels.length;
    srcLabels.add(label);
    srcChains.add(chain);
    DexFile? parsed;
    String? perr;
    try {
      parsed = DexFile(bytes);
    } catch (e) {
      perr = e.toString();
    }
    if (parsed == null) {
      dexStats.add(DexStat(label: label, strings: 0, types: 0, methods: 0, classes: 0, size: bytes.length, ok: false, error: perr ?? 'خطأ غير معروف'));
      return;
    }
    final DexFile df = parsed;
    _df = df;
    int definedMethods = 0;
    try {
      _nStr = df.stringCount;
      _nM = df.methodCount;
      _scat = Uint8List(_nStr);
      for (int i = 0; i < _nStr; i++) {
        final int len = df.strLen(i);
        if (len < 2 || len > 64) continue;
        _scat[i] = _classifyString(df.str(i));
      }
      _mflag = Uint8List(_nM);
      _mrule = Int16List(_nM);
      for (int i = 0; i < _nM; i++) {
        _mrule[i] = -1;
        final String cd = df.methodClassName(i);
        final String nm = df.methodName(i);
        int fl = 0;
        if (cd.startsWith('Lcom/android/billingclient/')) fl |= 17;
        for (int r = 0; r < _rules.length; r++) {
          final _Rule ru = _rules[r];
          if (cd.startsWith(ru.prefix) && (ru.names == null || ru.names!.contains(nm))) {
            _mrule[i] = r;
            fl |= 16;
            break;
          }
        }
        for (final _Ctx c in _ctx) {
          if (cd.startsWith(c.prefix) && c.names.contains(nm)) fl |= c.flag;
        }
        _mflag[i] = fl;
      }

      final int nClasses = df.classDefCount;
      for (int ci = 0; ci < nClasses; ci++) {
        if (ci % 300 == 0) {
          _p(_base + _span * (ci / (nClasses == 0 ? 1 : nClasses)), 'تحليل $label — ${fmtN(ci)} / ${fmtN(nClasses)} كلاس');
        }
        final String cd = df.classNameAt(ci);
        final ClassData? data = df.classDataAt(ci);
        final bool lib = _isLib(cd);
        int flagged = 0;
        if (data != null) {
          for (final MethodDef m in data.methods) {
            definedMethods++;
            final String mname = df.methodName(m.id);
            final String proto = df.protoOfMethod(m.id);
            int codeSize = 0;
            _added = 0;
            if (m.codeOff != 0 && m.codeOff + 16 <= bytes.length) {
              codeSize = df.u32(m.codeOff + 12);
              if (!lib) {
                _fl = 0;
                _hasSubs = false;
                _hasInapp = false;
                _hitMethods.clear();
                _periods.clear();
                _kws.clear();
                _codes.clear();
                _curs.clear();
                try {
                  df.scan(m.codeOff, _onRef);
                } catch (_) {}
                _evaluate(df, src, cd, mname, proto, m);
              }
            } else if (!lib) {
              _fl = 0;
              _hasSubs = false;
              _hasInapp = false;
              _hitMethods.clear();
              _periods.clear();
              _kws.clear();
              _codes.clear();
              _curs.clear();
            }
            flagged += _added;
            if (methods.length < _maxMethods) {
              methods.add(MethodInfo(cd, mname, proto, src, m.id, m.access, m.codeOff, codeSize, _added > 0));
            } else {
              methodsTruncated = true;
            }
          }
        }
        if (classes.length < _maxClasses) {
          classes.add(ClassInfo(cd, df.superNameAt(ci), src, data?.methods.length ?? 0, data?.fieldCount ?? 0, flagged));
        } else {
          classesTruncated = true;
        }
      }
      totalMethods += definedMethods;
      totalClasses += nClasses;
      totalStrings += df.stringCount;
      dexStats.add(DexStat(label: label, strings: df.stringCount, types: df.typeCount, methods: definedMethods, classes: nClasses, size: bytes.length, ok: true));
    } catch (e) {
      totalMethods += definedMethods;
      dexStats.add(DexStat(label: label, strings: df.stringCount, types: df.typeCount, methods: definedMethods, classes: df.classDefCount, size: bytes.length, ok: false, error: 'تحليل جزئي: $e'));
    }
  }

  void _evaluate(DexFile df, int src, String cd, String mname, String proto, MethodDef m) {
    final Locator loc = Locator(src, m.id, m.access, m.codeOff);
    final String file = '${srcLabels[src]} › ${smaliPath(cd)}';
    final String mdisp = '$mname$proto';
    final bool iapCtx = (_fl & 16) != 0;
    final bool billing = (_fl & 1) != 0;
    final int bonus = (_hasSubs || _hasInapp) ? 5 : 0;
    bool ruleHit = false;

    for (final int id in _hitMethods) {
      final _Rule ru = _rules[_mrule[id]];
      final String called = df.methodName(id);
      final String owner = shortClass(df.methodClassName(id));
      _add(ru.kind, mdisp, cd, file, ru.type, 'استدعاء $owner.$called', ru.conf + bonus, loc, <String>[called]);
      ruleHit = true;
    }
    if (_hasInapp && billing && !ruleHit) {
      _add('purchase', mdisp, cd, file, 'تحديد نوع منتج داخل التطبيق (inapp)', 'نص ثابت "inapp" مع استدعاءات فوترة', 70, loc, <String>['"inapp"']);
    }
    if (_hasSubs && billing) {
      _add('subscription', mdisp, cd, file, 'تحديد نوع منتج اشتراك (subs)', 'نص ثابت "subs" مع استدعاءات فوترة', 85, loc, <String>['"subs"']);
    }
    if (iapCtx) {
      for (final String p in _periods) {
        _add('subscription', mdisp, cd, file, 'مدة اشتراك', 'فترة $p = ${periodAr(p)}', billing ? 80 : 65, loc, <String>['"$p"']);
      }
      for (final String k in _kws) {
        _add('subscription', mdisp, cd, file, 'مؤشر نصي لاشتراك', 'نص ثابت "$k"', 50, loc, <String>['"$k"']);
      }
    }
    if (mname == 'onPurchasesUpdated') {
      _add('purchase', mdisp, cd, file, 'مستمع نتائج الشراء', 'تعريف دالة onPurchasesUpdated', billing ? 88 : 65, loc, <String>['onPurchasesUpdated']);
    }
    if (_purchaseNames.contains(mname)) {
      _add('purchase', mdisp, cd, file, 'دالة باسم يدل على معالجة شراء', 'اسم الدالة $mname', iapCtx ? 65 : 50, loc, <String>[mname]);
    }
    if (_subNames.contains(mname)) {
      _add('subscription', mdisp, cd, file, 'دالة باسم يدل على فحص اشتراك', 'اسم الدالة $mname', iapCtx ? 65 : 50, loc, <String>[mname]);
    }

    // الدول
    final bool geo = (_fl & 2) != 0;
    final bool cmp = (_fl & 8) != 0;
    final bool curCtx = (_fl & 4) != 0;
    if (geo) {
      if (_codes.isEmpty && _curs.isEmpty) {
        final CountryHit u = unknownHit ??= CountryHit(code: '??', name: 'دولة غير محددة', currency: '-', status: kUnknown);
        u.total++;
        if (u.evidences.length < 30) {
          u.evidences.add(CountryEvidence(cd, mdisp, 'فحص جغرافي (SIM / Locale / Geocoder) بدون رمز دولة ثابت داخل الدالة', file, loc, <String>['getSimCountryIso', 'getNetworkCountryIso', 'getCountry']));
        }
      }
      for (final String code in _codes) {
        _addCountry(
            code,
            cmp ? kConfirmed : kProbable,
            CountryEvidence(cd, mdisp, cmp ? 'رمز "$code" مع فحص جغرافي ومقارنة داخل نفس الدالة' : 'رمز "$code" مع فحص جغرافي (بدون مقارنة ظاهرة)', file, loc,
                <String>['"$code"', 'getSimCountryIso', 'getNetworkCountryIso', 'getCountry']));
      }
      for (final String cur in _curs) {
        final Country? c = countryByCurrency[cur];
        if (c != null) {
          _addCountry(c.code, kProbable, CountryEvidence(cd, mdisp, 'عملة "$cur" مع فحص جغرافي', file, loc, <String>['"$cur"']));
        }
      }
    } else if (curCtx && _curs.isNotEmpty) {
      for (final String cur in _curs) {
        final Country? c = countryByCurrency[cur];
        if (c != null) {
          _addCountry(c.code, kProbable, CountryEvidence(cd, mdisp, 'عملة "$cur" في سياق تسعير/عملة', file, loc, <String>['"$cur"']));
        }
      }
    } else if (_codes.length >= 8) {
      for (final String code in _codes) {
        _addCountry(code, kProbable, CountryEvidence(cd, mdisp, 'رمز "$code" ضمن قائمة دول في الكود (ليس بالضرورة قيداً جغرافياً)', file, loc, <String>['"$code"']));
      }
    }
  }
}
