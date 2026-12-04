# Zika Ludo — Flutter + Firebase starter

تطبيق اجتماعي عربي لغرف الدردشة العامة والخاصة والمحادثات، مع أساسيات المحفظة والهدايا وVIP ومستويات المستخدمين. ليس لعبة لودو تقليدية.

## التشغيل المحلي
- Flutter 3.24+ وDart 3.3+
- `flutter pub get`
- إعداد Firebase حسب `OWNER_SETUP.md` ثم `flutter run`

## محتويات الحزمة
- `lib/`: واجهة Flutter أولية وتسجيل الدخول.
- `firestore.rules` و`storage.rules`: قواعد أمان ابتدائية.
- `functions/`: وظائف خادمية للهدايا، VIP، Level، الحظر، والمكافآت.
- `firestore.indexes.json` و`firebase.json`: إعدادات النشر.
- `FINAL_SPEC_AR.md`: المواصفات الوظيفية.

## قواعد الحسابات
- المالك يبدأ Level 0 وVIP 0.
- Level وVIP منفصلان عن دور Super Admin.
- VIP يحتسب من إجمالي العملات المؤهلة التي أنفقها المستخدم في الدعم: VIP1=50,000، VIP2=125,000، VIP3=250,000، VIP4=500,000، VIP5=1,000,000، VIP6=2,500,000، VIP7=5,000,000.
- صلاحية Super Admin لا تُمنح من واجهة التطبيق؛ تُضبط عبر Custom Claims من بيئة موثوقة.

**تنبيه:** هذا مشروع تأسيسي غير منشور. راجع `OWNER_SETUP.md` قبل التشغيل. لم يتم اختبار بناء APK أو نشر Firebase في بيئة الإنشاء.
