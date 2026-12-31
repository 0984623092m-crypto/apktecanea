import 'package:college_app/data/sync_engine.dart';
import 'package:college_app/data/version.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRemote implements RemoteSource {
  final tables = <String, List<Json>>{};
  bool offline = false;
  int calls = 0;

  @override
  Future<List<Json>> fetch(
    String table, {
    String? column,
    DateTime? since,
    required int offset,
    required int limit,
  }) async {
    calls++;
    if (offline) throw Exception('offline');
    return (tables[table] ?? [])
        .where((r) => since == null || DateTime.parse(r[column!] as String).isAfter(since))
        .skip(offset)
        .take(limit)
        .toList();
  }
}

class FakeStore implements LocalStore {
  final data = <String, Map<String, Json>>{};
  final meta = <String, String>{};

  @override
  Future<void> write(
    String table, {
    bool replace = false,
    Map<String, Json> upserts = const {},
    List<String> deletes = const [],
  }) async {
    final t = data.putIfAbsent(table, () => {});
    if (replace) t.clear();
    t.addAll(upserts);
    deletes.forEach(t.remove);
  }

  @override
  String? readMeta(String key) => meta[key];

  @override
  Future<void> writeMeta(String key, String value) async => meta[key] = value;
}

Json file(String id, String at) => {'id': id, 'updated_at': at};

void main() {
  late FakeRemote remote;
  late FakeStore store;
  late SyncEngine engine;
  late DateTime clock;

  setUp(() {
    remote = FakeRemote()..tables['files'] = [file('a', '2026-12-01T10:00:00Z')];
    store = FakeStore();
    clock = DateTime.utc(2026, 12, 30, 9);
    engine = SyncEngine(remote, store, now: () => clock);
  });

  test('cooldown blocks a second sync unless forced', () async {
    expect(await engine.sync('s'), true);
    final calls = remote.calls;
    expect(await engine.sync('s'), false);
    expect(remote.calls, calls);
    expect(await engine.sync('s', force: true), true);
  });

  test('delta applies new rows and deletions', () async {
    await engine.sync('s');
    remote.tables['files'] = [file('b', '2026-12-30T10:00:00Z')];
    remote.tables['sync_deletions'] = [
      {'table_name': 'files', 'record_id': 'a', 'deleted_at': '2026-12-30T10:00:00Z'},
    ];
    clock = clock.add(const Duration(hours: 7));
    await engine.sync('s');
    expect(store.data['files']!.keys.toList(), ['b']);
  });

  test('scope change replaces local data', () async {
    await engine.sync('student:1:1');
    remote.tables['files'] = [file('c', '2026-01-01T00:00:00Z')];
    await engine.sync('student:1:2');
    expect(store.data['files']!.keys.toList(), ['c']);
  });

  test('failure keeps cached data and allows retry', () async {
    await engine.sync('s');
    final lastSync = store.meta['lastSync'];
    remote.offline = true;
    clock = clock.add(const Duration(days: 8));
    await expectLater(engine.sync('s'), throwsException);
    expect(store.data['files']!.keys.toList(), ['a']);
    expect(store.meta['lastSync'], lastSync);
    remote.offline = false;
    expect(await engine.sync('s'), true);
  });

  test('reads every page', () async {
    remote.tables['files'] = [for (var i = 0; i < 2500; i++) file('$i', '2026-12-01T10:00:00Z')];
    await engine.sync('s');
    expect(store.data['files']!.length, 2500);
  });

  test('version comparison is numeric', () {
    expect(isNewer('1.10.0', '1.9.0'), true);
    expect(isNewer('1.0.0', '1.0.0'), false);
  });
}
