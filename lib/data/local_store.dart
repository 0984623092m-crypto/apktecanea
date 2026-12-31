import 'package:hive_ce/hive.dart';

import 'sync_engine.dart';

class HiveStore implements LocalStore {
  static const settingsBox = 'settings';
  static const attendanceBox = 'attendance'; // لا يُمسح عند الخروج، مفتاحه لكل مستخدم
  static const _metaBox = 'sync_meta';
  static final _tables = ['departments', ...syncedTables.keys];

  static Future<void> open() async {
    for (final name in [settingsBox, attendanceBox, _metaBox, ..._tables]) {
      await Hive.openBox(name);
    }
  }

  @override
  Future<void> write(
    String table, {
    bool replace = false,
    Map<String, Json> upserts = const {},
    List<String> deletes = const [],
  }) async {
    final box = Hive.box(table);
    await box.putAll(upserts);
    // الإضافة قبل الحذف كي لا يبقى الجدول فارغاً إذا أُغلق التطبيق
    await box.deleteAll(
      replace ? box.keys.where((k) => !upserts.containsKey(k)).toList() : deletes,
    );
  }

  List<Json> rows(String table) => Hive.box(table).values.map((v) => Json.from(v as Map)).toList();

  @override
  String? readMeta(String key) => Hive.box(_metaBox).get(key) as String?;

  @override
  Future<void> writeMeta(String key, String value) => Hive.box(_metaBox).put(key, value);

  /// عند تسجيل الخروج: لا يرى المستخدم التالي بيانات من سبقه
  Future<void> clear() async {
    for (final name in [_metaBox, ..._tables]) {
      await Hive.box(name).clear();
    }
  }
}
