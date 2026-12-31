// محرك Delta Sync. بلا أي اعتماد على Flutter أو Supabase كي يُختبر وحده.

typedef Json = Map<String, dynamic>;

abstract class RemoteSource {
  /// صفوف [table] مرتبة، التي [column] فيها أحدث من [since] (أو الكل)
  Future<List<Json>> fetch(
    String table, {
    String? column,
    DateTime? since,
    required int offset,
    required int limit,
  });
}

abstract class LocalStore {
  Future<void> write(
    String table, {
    bool replace = false,
    Map<String, Json> upserts = const {},
    List<String> deletes = const [],
  });
  String? readMeta(String key);
  Future<void> writeMeta(String key, String value);
}

/// الجداول المتزامنة، ولكل منها العمود المميِّز للصف محلياً
const syncedTables = {
  'app_config': 'id',
  'subjects': 'id',
  'subject_groups': 'id',
  'student_subject_groups': 'subject_id',
  'files': 'id',
  'schedule_entries': 'id',
  'exams': 'id',
  'events': 'id',
};

class SyncEngine {
  SyncEngine(this.remote, this.local, {DateTime Function()? now}) : now = now ?? DateTime.now;

  static const cooldown = Duration(hours: 6);
  // يلتقط تغييرات تحذف صفاً من نطاق الرؤية دون أن تظهر في الفرق
  static const fullResyncEvery = Duration(days: 7);
  // هامش لمعاملات تأخر حفظها على السيرفر
  static const overlap = Duration(minutes: 5);
  static const pageSize = 1000;

  final RemoteSource remote;
  final LocalStore local;
  final DateTime Function() now;
  Future<bool>? _running;

  /// [scope] هو الدور والقسم والسنة، وتغيّره يفرض مزامنة كاملة.
  /// تعيد false إذا لم يحن وقت المزامنة.
  Future<bool> sync(String scope, {bool force = false}) =>
      _running ??= _sync(scope, force).whenComplete(() => _running = null);

  Future<bool> _sync(String scope, bool force) async {
    final started = now();
    final scopeChanged = local.readMeta('scope') != scope;
    if (!force && !scopeChanged && !_elapsed('lastSync', cooldown, started)) return false;
    final full = scopeChanged || _elapsed('lastFull', fullResyncEvery, started);

    // المحذوفات أولاً، كي لا يُمحى صف أُعيد إنشاؤه. في المزامنة الكاملة
    // تُقرأ لتقديم العلامة فقط، لأن الجداول تُستبدل بأكملها
    final deletions = await _fetchAll('sync_deletions', 'deleted_at', _since('sync_deletions'));
    for (final entry in syncedTables.entries) {
      final ids = [
        for (final d in deletions)
          if (d['table_name'] == entry.key) d['record_id'] as String,
      ];
      if (!full && ids.isNotEmpty) await local.write(entry.key, deletes: ids);
    }
    await _advance('sync_deletions', 'deleted_at', deletions);

    for (final entry in syncedTables.entries) {
      final table = entry.key;
      final rows = await _fetchAll(table, 'updated_at', full ? null : _since(table));
      await local.write(
        table,
        replace: full,
        upserts: {for (final r in rows) '${r[entry.value]}': r},
      );
      await _advance(table, 'updated_at', rows);
    }

    // departments صغير وبلا updated_at
    final departments = await _fetchAll('departments', null, null);
    await local.write(
      'departments',
      replace: true,
      upserts: {for (final r in departments) '${r['id']}': r},
    );

    if (full) {
      await local.writeMeta('lastFull', started.toIso8601String());
      await local.writeMeta('scope', scope);
    }
    await local.writeMeta('lastSync', started.toIso8601String());
    return true;
  }

  bool _elapsed(String key, Duration duration, DateTime at) {
    final last = DateTime.tryParse(local.readMeta(key) ?? '');
    // الفرق السالب يعني أن ساعة الهاتف أُرجعت
    return last == null || at.difference(last).isNegative || at.difference(last) >= duration;
  }

  DateTime? _since(String table) =>
      DateTime.tryParse(local.readMeta('since:$table') ?? '')?.subtract(overlap);

  /// العلامة من توقيت السيرفر لا من ساعة الهاتف
  Future<void> _advance(String table, String column, List<Json> rows) async {
    if (rows.isEmpty) return;
    final newest = rows
        .map((r) => DateTime.parse(r[column] as String))
        .reduce((a, b) => a.isAfter(b) ? a : b);
    await local.writeMeta('since:$table', newest.toUtc().toIso8601String());
  }

  Future<List<Json>> _fetchAll(String table, String? column, DateTime? since) async {
    final all = <Json>[];
    while (true) {
      final page = await remote.fetch(
        table,
        column: column,
        since: since,
        offset: all.length,
        limit: pageSize,
      );
      all.addAll(page);
      if (page.length < pageSize) return all;
    }
  }
}
