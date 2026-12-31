import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/providers.dart';
import 'subject_dialog.dart';
import 'subject_screen.dart';

class SubjectsScreen extends ConsumerStatefulWidget {
  const SubjectsScreen({super.key, required this.user, required this.onRefresh});

  final User user;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  String _query = '';
  late int _department = Claims.of(widget.user).departmentId ?? 1;
  late int _year = Claims.of(widget.user).yearNumber ?? 1;

  // إدارة المواد للمالك وحده، والسيرفر يفرض ذلك
  bool get _isOwner => Claims.of(widget.user).role == 'owner';

  Future<void> _change(Future<dynamic> Function(SupabaseClient) action) async {
    final messenger = ScaffoldMessenger.of(context);
    final client = ref.read(supabaseProvider);
    try {
      await action(client);
      if (mounted) await widget.onRefresh();
    } catch (e) {
      debugPrint('subject change failed: $e');
      messenger.showSnackBar(const SnackBar(content: Text('تعذر الحفظ، تحقق من الإنترنت')));
    }
  }

  Future<void> _add() async {
    final fields = await showSubjectDialog(context);
    if (fields == null || !mounted) return;
    await _change(
      (c) => c.from('subjects').insert({
        ...fields,
        'department_id': _department,
        'year_number': _year,
      }),
    );
  }

  Future<void> _edit(Map<String, dynamic> subject) async {
    final fields = await showSubjectDialog(context, subject: subject);
    if (fields == null || !mounted) return;
    await _change((c) => c.from('subjects').update(fields).eq('id', subject['id'] as String));
  }

  Future<void> _delete(Map<String, dynamic> subject) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('حذف "${subject['name']}"؟'),
        content: const Text('ستُحذف ملفاتها وفئاتها ومواعيدها وامتحاناتها نهائياً.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('تراجع')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _change((c) => c.from('subjects').delete().eq('id', subject['id'] as String));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final subjects =
        store
            .rows('subjects')
            .where(
              (s) =>
                  (!_isOwner || (s['department_id'] == _department && s['year_number'] == _year)) &&
                  (s['name'] as String).contains(_query),
            )
            .toList()
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    final departments = store.rows('departments')
      ..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));

    return Scaffold(
      appBar: AppBar(title: const Text('المواد')),
      floatingActionButton: _isOwner
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('مادة'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (_isOwner && departments.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _department,
                      decoration: const InputDecoration(labelText: 'القسم'),
                      items: [
                        for (final d in departments)
                          DropdownMenuItem(value: d['id'] as int, child: Text(d['name'] as String)),
                      ],
                      onChanged: (v) => setState(() => _department = v!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _year,
                      decoration: const InputDecoration(labelText: 'السنة'),
                      items: [
                        for (var y = 1; y <= 5; y++)
                          DropdownMenuItem(value: y, child: Text('السنة $y')),
                      ],
                      onChanged: (v) => setState(() => _year = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث عن مادة',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 8),
            if (subjects.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('لا توجد مواد', textAlign: TextAlign.center),
              ),
            for (final s in subjects)
              Card(
                child: ListTile(
                  title: Text(s['name'] as String),
                  subtitle: Text('السنة ${s['year_number']} • الفصل ${s['semester']}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          SubjectScreen(user: widget.user, subjectId: s['id'] as String),
                    ),
                  ),
                  trailing: _isOwner
                      ? PopupMenuButton<String>(
                          onSelected: (v) => v == 'edit' ? _edit(s) : _delete(s),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('تغيير الاسم')),
                            PopupMenuItem(value: 'delete', child: Text('حذف')),
                          ],
                        )
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
