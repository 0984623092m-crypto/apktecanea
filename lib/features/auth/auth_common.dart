import 'package:supabase_flutter/supabase_flutter.dart';

/// الرقم الجامعي يُحوَّل داخلياً إلى بريد
String universityEmail(String id) => '${id.trim().toLowerCase()}@uni.local';

String? validateUniversityId(String? v) =>
    RegExp(r'^[0-9A-Za-z_-]{3,30}$').hasMatch(v?.trim() ?? '') ? null : 'أدخل رقماً جامعياً صحيحاً';

String? validatePassword(String? v) =>
    (v?.length ?? 0) >= 8 ? null : 'كلمة المرور 8 محارف على الأقل';

String? validateEmail(String? v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '')
    ? null
    : 'أدخل بريداً إلكترونياً صحيحاً';

String authMessage(Object error) => switch (error) {
  AuthRetryableFetchException() => 'تحقق من اتصال الإنترنت',
  AuthException(code: 'invalid_credentials') => 'الرقم الجامعي أو كلمة المرور خطأ',
  AuthException(code: 'user_already_exists') => 'هذا الرقم الجامعي مسجل. راجع مشرف سنتك',
  _ => 'تعذر إتمام العملية، حاول لاحقاً',
};
