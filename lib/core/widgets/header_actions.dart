import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import '../../features/admin/approvals_screen.dart';
import '../theme.dart';
import '../theme_mode.dart';

/// زرا الإشعارات والحساب في رأس الصفحات
class HeaderActions extends ConsumerWidget {
  const HeaderActions({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final study = myStudy(store, Claims.of(user));
    final exam = nextExam(study.rows('exams'), DateTime.now());
    final alerts = [
      for (final e in store.rows('events').where((e) => e['is_pinned'] == true))
        e['title'] as String,
      if (exam != null) 'امتحان ${study.subjects[exam['subject_id']]!['name']} قريباً',
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _round(
          tooltip: 'الإشعارات',
          onTap: () => _showAlerts(context, alerts),
          child: Badge(
            isLabelVisible: alerts.isNotEmpty,
            backgroundColor: gold,
            smallSize: 9,
            child: const Icon(Icons.notifications_none, color: Colors.white),
          ),
        ),
        const SizedBox(width: 10),
        _round(
          tooltip: 'حسابي',
          onTap: () => _showAccount(context, ref),
          ring: true,
          child: const Icon(Icons.person, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  void _showAlerts(BuildContext context, List<String> alerts) {
    final canApprove = Claims.of(user).canApprove;
    final navigator = Navigator.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (canApprove)
              ListTile(
                leading: const Icon(Icons.how_to_reg),
                title: const Text('طلبات التسجيل'),
                onTap: () {
                  Navigator.pop(context);
                  navigator.push(MaterialPageRoute(builder: (_) => const ApprovalsScreen()));
                },
              ),
            for (final alert in alerts)
              ListTile(leading: const Icon(Icons.notifications_none), title: Text(alert)),
            if (alerts.isEmpty && !canApprove) const ListTile(title: Text('لا إشعارات')),
          ],
        ),
      ),
    );
  }

  void _showAccount(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ThemeSwitcher(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('تسجيل الخروج'),
                onTap: () {
                  Navigator.pop(context);
                  signOut(ref);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _round({
    required String tooltip,
    required VoidCallback onTap,
    required Widget child,
    bool ring = false,
  }) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.white.withValues(alpha: 0.10),
      shape: CircleBorder(side: ring ? const BorderSide(color: gold, width: 2) : BorderSide.none),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(dimension: 48, child: Center(child: child)),
      ),
    ),
  );
}
