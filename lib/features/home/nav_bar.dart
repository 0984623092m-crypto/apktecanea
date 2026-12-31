import 'package:flutter/material.dart';

import '../../core/theme.dart';

const _items = [
  (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
  (Icons.calendar_today_outlined, Icons.calendar_today, 'الجدول'),
  (Icons.library_books_outlined, Icons.library_books, 'المواد'),
  (Icons.local_activity_outlined, Icons.local_activity, 'الفعاليات'),
  (Icons.map_outlined, Icons.map, 'المخطط'),
];

/// شريط سفلي عائم بخط ذهبي فوق التبويب المختار
class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: Material(
          color: dark ? const Color(0xFF141D2E) : Colors.white,
          elevation: 8,
          shadowColor: navy.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (final (i, item) in _items.indexed)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelected(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 3,
                          width: 44,
                          color: i == selected ? gold : Colors.transparent,
                        ),
                        const SizedBox(height: 8),
                        Icon(
                          i == selected ? item.$2 : item.$1,
                          color: i == selected ? gold : theme.colorScheme.outline,
                        ),
                        Text(
                          item.$3,
                          style: TextStyle(
                            fontSize: 11,
                            color: i == selected ? gold : theme.colorScheme.outline,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
