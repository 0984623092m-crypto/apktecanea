import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../data/local_store.dart';

/// نهاري / ليلي / حسب الجهاز، ويُحفظ على الهاتف
class ThemeModeNotifier extends Notifier<ThemeMode> {
  Box get _box => Hive.box(HiveStore.settingsBox);

  @override
  ThemeMode build() => ThemeMode.values.asNameMap()[_box.get('theme')] ?? ThemeMode.system;

  void set(ThemeMode mode) {
    state = mode;
    _box.put('theme', mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeSwitcher extends ConsumerWidget {
  const ThemeSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(value: ThemeMode.light, label: Text('نهاري'), icon: Icon(Icons.light_mode)),
        ButtonSegment(value: ThemeMode.dark, label: Text('ليلي'), icon: Icon(Icons.dark_mode)),
        ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
      ],
      selected: {ref.watch(themeModeProvider)},
      onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
    );
  }
}
