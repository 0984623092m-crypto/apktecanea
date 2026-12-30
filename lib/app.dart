import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'core/theme_mode.dart';
import 'data/providers.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/pending_screen.dart';
import 'features/home/home_screen.dart';

class CollegeApp extends ConsumerWidget {
  const CollegeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return MaterialApp(
      // مفتاح لكل مستخدم كي تُغلق الشاشات المفتوحة عند تبديل الحساب
      key: ValueKey(session?.user.id),
      title: 'تطبيق الكلية',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('ar'), // يضبط الاتجاه من اليمين إلى اليسار
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: switch (session) {
        null => const LoginScreen(),
        final s when Claims.of(s.user).isPending => const PendingScreen(),
        final s => HomeScreen(user: s.user),
      },
    );
  }
}
