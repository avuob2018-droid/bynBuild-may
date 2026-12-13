# PURCHASE SCANNER X

محرك تحليل المشتريات والاشتراكات داخل ملفات APK / XAPK / APKS (Flutter، واجهة عربية RTL).

## البناء عبر GitHub Actions
1. ارفع محتويات هذا المجلد إلى مستودع GitHub (الفرع `main`).
2. من تبويب **Actions** شغّل **Build APK** (أو يعمل تلقائياً عند الدفع).
3. بعد النجاح، نزّل **purchase-scanner-x-apk** من Artifacts.

يولّد الـ workflow مجلد `android/` الرسمي تلقائياً، ثم ينفّذ `flutter analyze` ثم `flutter build apk --release`.

## كيف يعمل التحليل
- فتح الأرشيف (والأرشيفات المتداخلة في XAPK/APKS) وقراءة كل `classes*.dex`.
- تحليل جداول DEX (strings/types/methods/classes) وتفكيك أجسام الدوال إلى Smali.
- كشف مؤشرات الشراء والاشتراك (Google Play Billing، AIDL، Amazon، Huawei، RevenueCat…) من الاستدعاءات والنصوص الفعلية.
- كشف الدول من رموز الدول والعملات المرتبطة بفحوص جغرافية داخل الكود.

## حدود التحليل
تحليل ساكن فقط: الكود المشفّر أو المحمّل ديناميكياً أو المتحقق منه من الخادم لا يظهر. الحزم متعددة DEX الكبيرة جداً تستهلك ذاكرة أكبر.
