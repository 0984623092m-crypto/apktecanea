import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/notifications.dart';
import '../../data/providers.dart';
import 'auth_common.dart';

class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  String? _message;
  bool _busy = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // عند فتح الإشعار والعودة إلى التطبيق
    _lifecycle = AppLifecycleListener(onResume: _check);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _watch();
      _check();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _watch() async {
    final uid = ref.read(sessionProvider)?.user.id;
    if (uid == null) return;
    try {
      await startApprovalWatch(uid);
    } catch (e) {
      debugPrint('approval watch failed: $e');
    }
  }

  /// تجديد الرمز يجلب الدور الجديد بعد الموافقة
  Future<void> _check() async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(supabaseProvider).auth.refreshSession();
      if (mounted) setState(() => _message = 'لم تتم الموافقة بعد');
    } on AuthRetryableFetchException catch (e) {
      if (mounted) setState(() => _message = authMessage(e));
    } on AuthException {
      // الحساب رُفض وحُذف
      if (mounted) await signOut(ref);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.hourglass_top, size: 64),
              const SizedBox(height: 16),
              const Text(
                'حسابك بانتظار موافقة مشرف السنة\nسيصلك إشعار عند قبوله',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (_message != null) ...[const SizedBox(height: 8), Text(_message!)],
              const SizedBox(height: 24),
              FilledButton(onPressed: _busy ? null : _check, child: const Text('تحقق الآن')),
              TextButton(onPressed: () => signOut(ref), child: const Text('تسجيل الخروج')),
            ],
          ),
        ),
      ),
    );
  }
}
