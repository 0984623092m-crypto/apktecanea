import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

// RLS تحدد الطلبات التي يراها كل دور
final _pendingProvider = FutureProvider.autoDispose(
  (ref) => ref
      .watch(supabaseProvider)
      .from('profiles')
      .select('user_id, full_name, university_id, phone, year_number')
      .eq('is_approved', false)
      .order('full_name', ascending: true),
);

class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  Future<void> _review(BuildContext context, WidgetRef ref, String action, String userId) async {
    final messenger = ScaffoldMessenger.of(context);
    final client = ref.read(supabaseProvider);
    if (action == 'reject_student') {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('رفض الطلب وحذف الحساب؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('تراجع')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('رفض')),
          ],
        ),
      );
      if (sure != true) return;
    }
    try {
      await client.rpc(action, params: {'target': userId});
    } catch (e) {
      debugPrint('$action failed: $e');
      messenger.showSnackBar(const SnackBar(content: Text('تعذر تنفيذ العملية')));
    }
    if (context.mounted) ref.invalidate(_pendingProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات التسجيل')),
      body: ref
          .watch(_pendingProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(_pendingProvider),
                child: const Text('تعذر التحميل، أعد المحاولة'),
              ),
            ),
            data: (list) => list.isEmpty
                ? const Center(child: Text('لا توجد طلبات'))
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final p in list)
                        Card(
                          child: ListTile(
                            title: Text(p['full_name'] as String),
                            subtitle: Text(
                              '${p['university_id']} • سنة ${p['year_number']} • ${p['phone'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'قبول',
                                  icon: const Icon(Icons.check),
                                  onPressed: () => _review(
                                    context,
                                    ref,
                                    'approve_student',
                                    p['user_id'] as String,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'رفض',
                                  icon: const Icon(Icons.close),
                                  onPressed: () => _review(
                                    context,
                                    ref,
                                    'reject_student',
                                    p['user_id'] as String,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
    );
  }
}
