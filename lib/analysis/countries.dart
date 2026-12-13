class Country {
  final String code;
  final String name;
  final String currency;
  const Country(this.code, this.name, this.currency);
}

const List<String> _raw = <String>[
  'SA|السعودية|SAR', 'AE|الإمارات|AED', 'EG|مصر|EGP', 'KW|الكويت|KWD', 'QA|قطر|QAR',
  'BH|البحرين|BHD', 'OM|عُمان|OMR', 'JO|الأردن|JOD', 'LB|لبنان|LBP', 'IQ|العراق|IQD',
  'SY|سوريا|SYP', 'YE|اليمن|YER', 'PS|فلسطين|-', 'IL|إسرائيل|ILS', 'MA|المغرب|MAD',
  'DZ|الجزائر|DZD', 'TN|تونس|TND', 'LY|ليبيا|LYD', 'SD|السودان|SDG', 'TR|تركيا|TRY',
  'IR|إيران|IRR', 'PK|باكستان|PKR', 'AF|أفغانستان|AFN', 'IN|الهند|INR', 'BD|بنغلاديش|BDT',
  'LK|سريلانكا|LKR', 'ID|إندونيسيا|IDR', 'MY|ماليزيا|MYR', 'SG|سنغافورة|SGD', 'TH|تايلاند|THB',
  'VN|فيتنام|VND', 'PH|الفلبين|PHP', 'CN|الصين|CNY', 'JP|اليابان|JPY', 'KR|كوريا الجنوبية|KRW',
  'HK|هونغ كونغ|HKD', 'TW|تايوان|TWD', 'AU|أستراليا|AUD', 'NZ|نيوزيلندا|NZD', 'US|الولايات المتحدة|USD',
  'CA|كندا|CAD', 'MX|المكسيك|MXN', 'BR|البرازيل|BRL', 'AR|الأرجنتين|ARS', 'CL|تشيلي|CLP',
  'CO|كولومبيا|COP', 'PE|بيرو|PEN', 'GB|المملكة المتحدة|GBP', 'DE|ألمانيا|EUR', 'FR|فرنسا|EUR',
  'ES|إسبانيا|EUR', 'IT|إيطاليا|EUR', 'NL|هولندا|EUR', 'BE|بلجيكا|EUR', 'PT|البرتغال|EUR',
  'GR|اليونان|EUR', 'AT|النمسا|EUR', 'IE|أيرلندا|EUR', 'FI|فنلندا|EUR', 'CH|سويسرا|CHF',
  'SE|السويد|SEK', 'NO|النرويج|NOK', 'DK|الدنمارك|DKK', 'PL|بولندا|PLN', 'CZ|التشيك|CZK',
  'HU|المجر|HUF', 'RO|رومانيا|RON', 'UA|أوكرانيا|UAH', 'RU|روسيا|RUB', 'ZA|جنوب أفريقيا|ZAR',
  'NG|نيجيريا|NGN', 'KE|كينيا|KES', 'ET|إثيوبيا|ETB', 'KZ|كازاخستان|KZT', 'SO|الصومال|SOS',
  'MR|موريتانيا|MRU', 'DJ|جيبوتي|DJF', 'KM|جزر القمر|KMF',
];

Map<String, Country> _buildByCode() {
  final Map<String, Country> m = <String, Country>{};
  for (final String s in _raw) {
    final List<String> p = s.split('|');
    m[p[0]] = Country(p[0], p[1], p[2]);
  }
  return m;
}

Map<String, Country> _buildByCurrency() {
  final Map<String, List<Country>> tmp = <String, List<Country>>{};
  for (final Country c in countryByCode.values) {
    if (c.currency == '-') continue;
    tmp.putIfAbsent(c.currency, () => <Country>[]).add(c);
  }
  final Map<String, Country> out = <String, Country>{};
  tmp.forEach((String k, List<Country> v) {
    if (v.length == 1) out[k] = v.first;
  });
  return out;
}

final Map<String, Country> countryByCode = _buildByCode();

/// العملات الفريدة فقط (اليورو مثلاً يخص عدة دول فلا يُنسب لدولة واحدة).
final Map<String, Country> countryByCurrency = _buildByCurrency();

String flagEmoji(String code) {
  if (code.length != 2 || code == '??') return '🌐';
  final int a = code.codeUnitAt(0) - 65;
  final int b = code.codeUnitAt(1) - 65;
  if (a < 0 || a > 25 || b < 0 || b > 25) return '🌐';
  return String.fromCharCodes(<int>[0x1F1E6 + a, 0x1F1E6 + b]);
}
