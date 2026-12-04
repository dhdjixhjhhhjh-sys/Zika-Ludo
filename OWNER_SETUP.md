# إعداد Zika Ludo — خطوات المالك

## ما تم تجهيزه
- مشروع Flutter الأساسي مع إضافات Firebase Authentication / Firestore / Storage / Functions.
- قواعد Firestore وStorage مقفلة افتراضياً، ولا تسمح للعميل بتعديل الأرصدة أو VIP أو الصلاحيات.
- Cloud Functions لمعالجة الهدايا بمعاملة ذرية، احتساب VIP من إجمالي الدعم المرسل، ونقاط Level القابلة للتعديل، والحظر ومنح VIP والمكافأة كل ساعة.
- حساب المالك في بيانات العرض يبدأ Level 0 وVIP 0؛ هذا ليس إنشاء حساب مالك حقيقي ولا يمنح صلاحية إدارية.

## مطلوب مرة واحدة داخل حسابك
1. أنشئ مشروعاً في Firebase Console وأضف تطبيق Android بمعرّف الحزمة `com.example.zika_ludo` (يمكن تغييره لاحقاً).
2. فعّل Authentication: Phone وGoogle وFacebook، وأكمل إعدادات Google/Meta ومفاتيح SHA.
3. أنشئ Firestore Database وStorage في المنطقة المناسبة.
4. ثبّت Node.js 20 وFirebase CLI، ثم من جذر المشروع نفّذ: `firebase login` ثم `firebase use --add` واختر مشروعك.
5. شغّل `flutter create .` لإنشاء مجلدات Android/iOS، وضع `google-services.json` في `android/app/` واتبع إعداد FlutterFire لإضافة `firebase_options.dart`.
6. نفّذ `flutterfire configure` ثم `flutter pub get`.
7. من `functions/`: `npm install` ثم `npm run build`.
8. انشر القواعد والوظائف: `firebase deploy --only firestore:rules,firestore:indexes,storage,functions`.
9. أنشئ حسابك عبر تسجيل الدخول أولاً، ثم امنح UID الخاص بك Custom Claim باسم `superAdmin=true` من بيئة موثوقة باستخدام Firebase Admin SDK. لا تضع مفتاح Admin SDK داخل التطبيق أو GitHub.
10. أنشئ مستند `users/{UID}` و`wallets/{UID}` لحسابك بقيم `isOwner:true`, `level:0`, `vipLevel:0`, `levelPoints:0`, `supportSpentCoins:0`, `isBanned:false`, ورصيد العملات المطلوب. لا تضع UID في الكود العام.
11. أنشئ `levelConfig/default` بالقيم `{ "thresholds": [0,1000,5000,15000,30000,60000,100000,200000], "ownerLevelPointsPerCoin": 1 }`. هذه قيم بداية قابلة للتعديل من لوحة المالك لاحقاً.
12. أنشئ `levelConfig/rewards` بالقيم `{ "coinsPerHour": 100, "maxAccrualHours": 24 }`. سقف 24 ساعة اختيار آمن مؤقت، ويمكن تغييره بعد قرارك.

## حدود النسخة الحالية
هذه حزمة مصدر وتأسيس Backend وليست تطبيقاً منشوراً. لم يتم تشغيل Flutter analyzer أو بناء APK في بيئة الإنشاء لعدم توفر Flutter SDK، ولم يتم نشر Firebase لعدم توفر دخولك ومفاتيح مشروعك. تسجيل الدخول الموجود في الواجهة يحتاج إعدادات Firebase/Google/Meta. واجهة الدردشة الحالية ما زالت تستخدم مخزن بيانات محلياً؛ يلزم توصيل الشاشات بـ Firestore/Functions قبل اعتبارها دردشة متعددة المستخدمين. الصوت الحي يحتاج مزوداً مثل LiveKit/Agora ومفاتيح خادم. لا تستخدم عملات مدفوعة أو معاملات مالية قبل مراجعة أمنية وقانونية.
