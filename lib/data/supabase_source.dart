import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_engine.dart';

class SupabaseSource implements RemoteSource {
  SupabaseSource(this.client);

  final SupabaseClient client;

  @override
  Future<List<Json>> fetch(
    String table, {
    String? column,
    DateTime? since,
    required int offset,
    required int limit,
  }) async {
    var filter = client.from(table).select();
    if (column != null && since != null) {
      filter = filter.gt(column, since.toUtc().toIso8601String());
    }
    // ترتيب ثابت كي لا تتكرر الصفوف أو تسقط بين الصفحات
    final key = syncedTables[table] ?? 'id';
    final ordered = column == null
        ? filter.order(key, ascending: true)
        : filter.order(column, ascending: true).order(key, ascending: true);
    return await ordered.range(offset, offset + limit - 1);
  }
}
