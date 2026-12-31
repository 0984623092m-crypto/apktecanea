import 'package:flutter/material.dart';

/// ألوان الحالات: تحذير، حرمان/خطر، معلومات
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.warning, required this.danger, required this.info});

  final Color warning;
  final Color danger;
  final Color info;

  @override
  StatusColors copyWith({Color? warning, Color? danger, Color? info}) => StatusColors(
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    info: info ?? this.info,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(
          warning: Color.lerp(warning, other.warning, t)!,
          danger: Color.lerp(danger, other.danger, t)!,
          info: Color.lerp(info, other.info, t)!,
        );
}

/// ألوان الهوية، ومنها تتغير ألوان التطبيق كلها
const navy = Color(0xFF0F2A4A);
const navyDeep = Color(0xFF081A31);
const gold = Color(0xFFD9AE5F);

final darkTheme = _theme(
  brightness: Brightness.dark,
  background: const Color(0xFF0B1220),
  card: const Color(0xFF141D2E),
  border: const Color(0xFF3D3524),
  primary: gold,
  onPrimary: navyDeep,
  status: const StatusColors(
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    info: Color(0xFF60A5FA),
  ),
);

// درجات أغمق في النهاري كي تبقى مقروءة على الخلفية الفاتحة
final lightTheme = _theme(
  brightness: Brightness.light,
  background: const Color(0xFFF7F8FB),
  card: Colors.white,
  border: const Color(0xFFEADFC8),
  primary: const Color(0xFF8A621A), // ذهبي غامق ليُقرأ على الأبيض
  onPrimary: Colors.white,
  status: const StatusColors(
    warning: Color(0xFFB45309),
    danger: Color(0xFFB91C1C),
    info: Color(0xFF1D4ED8),
  ),
);

ThemeData _theme({
  required Brightness brightness,
  required Color background,
  required Color card,
  required Color border,
  required Color primary,
  required Color onPrimary,
  required StatusColors status,
}) {
  final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    surface: background,
    onSurface: brightness == Brightness.light ? navy : null,
    error: status.danger,
    outlineVariant: border,
  );
  final radius = BorderRadius.circular(14);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(backgroundColor: background, scrolledUnderElevation: 0),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    extensions: [status],
  );
}
