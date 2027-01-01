import 'package:flutter/material.dart';

final _radius = BorderRadius.circular(20);

/// شكل حقول شاشتي الدخول وإنشاء الحساب
InputDecoration authDecoration(BuildContext context, [String? hint]) {
  final scheme = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: _radius,
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    hintText: hint,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
    enabledBorder: border(scheme.outlineVariant),
    focusedBorder: border(scheme.primary, 1.5),
    errorBorder: border(scheme.error),
    focusedErrorBorder: border(scheme.error, 1.5),
  );
}

final authButtonStyle = FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(64),
  shape: RoundedRectangleBorder(borderRadius: _radius),
  textStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w700),
);

/// الخط المزخرف وأسماء الأقسام أسفل شاشة الدخول
class DepartmentsFooter extends StatelessWidget {
  const DepartmentsFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final faded = color.withValues(alpha: 0.5);
    Widget dot(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: faded, shape: BoxShape.circle),
    );
    final line = Expanded(child: Container(height: 1, color: faded));
    return Column(
      children: [
        SizedBox(
          width: 230,
          child: Row(children: [dot(5), line, dot(5), dot(9), dot(5), line, dot(5)]),
        ),
        const SizedBox(height: 8),
        Text('بيئة   •   حيوية   •   أغذية', style: TextStyle(color: color, fontSize: 15)),
      ],
    );
  }
}
