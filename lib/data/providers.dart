import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_store.dart';
import 'supabase_source.dart';
import 'sync_engine.dart';

final supabaseProvider = Provider((ref) => Supabase.instance.client);
final storeProvider = Provider((ref) => HiveStore());
final syncProvider = Provider(
  (ref) => SyncEngine(SupabaseSource(ref.watch(supabaseProvider)), ref.watch(storeProvider)),
);

final _authEvents = StreamProvider((ref) => ref.watch(supabaseProvider).auth.onAuthStateChange);

/// الجلسة المحفوظة تعمل دون إنترنت
final sessionProvider = Provider<Session?>((ref) {
  ref.watch(_authEvents);
  return ref.watch(supabaseProvider).auth.currentSession;
});

/// الدور والقسم والسنة كما وضعها السيرفر في app_metadata
class Claims {
  const Claims(this.role, this.departmentId, this.yearNumber);

  factory Claims.of(User user) => Claims(
    user.appMetadata['role'] as String? ?? 'pending',
    user.appMetadata['department_id'] as int?,
    user.appMetadata['year_number'] as int?,
  );

  final String role;
  final int? departmentId;
  final int? yearNumber;

  bool get isPending => role == 'pending';
  bool get canApprove => const ['owner', 'admin', 'supervisor'].contains(role);
  String get scope => '$role:$departmentId:$yearNumber';
}

Future<void> signOut(WidgetRef ref) async {
  final client = ref.read(supabaseProvider);
  final store = ref.read(storeProvider);
  try {
    await client.auth.signOut();
  } on AuthException {
    // دون إنترنت: الجلسة المحلية تُمسح على أي حال
  }
  await store.clear();
}
