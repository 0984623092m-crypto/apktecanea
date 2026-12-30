# تطبيق الكلية

## 1. Supabase
1. أنشئ مشروعاً، والصق `supabase/schema.sql` في SQL Editor ونفّذه.
2. من إعدادات Authentication عطّل **Confirm email**.
3. أنشئ حسابك من التطبيق، ثم نفّذ (بأحرف صغيرة):
   `update public.profiles set role='owner' where university_id='رقمك';`
4. ثم سجّل الخروج والدخول.

## 2. بناء APK عبر GitHub Actions
1. ارفع محتوى المشروع إلى مستودع **خاص**، فرع `main`.
2. من Settings ثم Secrets and variables ثم Actions ثم Variables أضف:
   `SUPABASE_URL` و `SUPABASE_KEY` (المفتاح العام publishable/anon فقط).
3. من تبويب Actions شغّل **Android APK** ونزّل الملف `apk`.

هذه نسخة تجريبية موقّعة بمفتاح مؤقت: احذفها قبل تثبيت نسخة أحدث.
لا توزّعها على الطلاب قبل إعداد Keystore دائم.

## 3. دالة الرفع
1. أنشئ مستودعاً **عاماً** للملفات فيه README.
2. أضف في Supabase Secrets: `GITHUB_TOKEN` (صلاحية Contents لهذا المستودع فقط) و `GITHUB_REPO` (`user/repo`).
3. `supabase functions deploy upload-to-github`
