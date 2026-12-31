import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'file_store.dart';
import 'local_store.dart';
import 'schedule_logic.dart';
import 'supabase_source.dart';
import 'sync_engine.dart';

final supabaseProvider = Provider((ref) => Supabase.instance.client);
final storeProvider = Provider((ref) => HiveStore());
final syncProvider = Provider(
  (ref) => SyncEngine(SupabaseSource(ref.watch(supabaseProvider)), ref.watch(storeProvider)),
);

final fileStoreProvider = FutureProvider((ref) => FileStore.open());

/// يزداد عند تغير البيانات المحلية كي تُعاد قراءتها
class Revision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final revisionProvider = NotifierProvider<Revision, int>(Revision.new);

/// مزامنة ثم تحديث الشاشات. تعيد false عند الفشل
Future<bool> runSync(WidgetRef ref, User user, {bool force = false}) async {
  final engine = ref.read(syncProvider);
  final revision = ref.read(revisionProvider.notifier);
  try {
    await engine.sync('${user.id}:${Claims.of(user).scope}', force: force);
    return true;
  } catch (e) {
    debugPrint('sync failed: $e');
    return false;
  } finally {
    revision.bump();
  }
}

/// صفوف مواد قسم وسنة المستخدم وفئته (المالك والإداري يرون أكثر من ذلك)
({Map<String, Item> subjects, List<Item> Function(String table) rows}) myStudy(
  HiveStore store,
  Claims claims,
) {
  final subjects = {
    for (final s in store.rows('subjects'))
      if (s['department_id'] == claims.departmentId && s['year_number'] == claims.yearNumber)
        s['id'] as String: s,
  };
  final groups = myGroups(store);
  return (
    subjects: subjects,
    rows: (table) => store
        .rows(table)
        .where((r) => subjects.containsKey(r['subject_id']) && visibleFor(r, groups))
        .toList(),
  );
}

/// اختيارات الفئات: المادة ثم الفئة
Map<String, String> myGroups(HiveStore store) => {
  for (final r in store.rows('student_subject_groups'))
    r['subject_id'] as String: r['group_id'] as String,
};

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
