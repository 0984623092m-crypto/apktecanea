import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../core/widgets/header_actions.dart';
import '../../core/widgets/navy_header.dart';
import '../../data/attendance.dart';
import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import 'subject_card.dart';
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
  // الفصل الثاني من شباط إلى تموز تقريباً
  late int _semester = DateTime.now().month >= 2 && DateTime.now().month <= 7 ? 2 : 1;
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
    final fields = await showSubjectDialog(context, semester: _semester);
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

  void _showFilters(List<Map<String, dynamic>> departments) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, redraw) {
          void apply(VoidCallback change) {
            setState(change);
            redraw(() {});
          }

          Widget group(String title, List<(String, bool, VoidCallback)> options) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title),
              Wrap(
                spacing: 8,
                children: [
                  for (final (label, selected, pick) in options)
                    ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => apply(pick),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isOwner) ...[
                    group('القسم', [
                      for (final d in departments)
                        (
                          d['name'] as String,
                          _department == d['id'],
                          () => _department = d['id'] as int,
                        ),
                    ]),
                    group('السنة', [
                      for (var y = 1; y <= 5; y++) ('$y', _year == y, () => _year = y),
                    ]),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final claims = Claims.of(widget.user);
    final subjects =
        store
            .rows('subjects')
            .where(
              (s) =>
                  (!_isOwner || (s['department_id'] == _department && s['year_number'] == _year)) &&
                  s['semester'] == _semester &&
                  '${s['name']} ${s['code'] ?? ''}'.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    final departments = store.rows('departments')
      ..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
    final shownDepartment = _isOwner ? _department : claims.departmentId;
    final departmentName = departments
        .where((d) => d['id'] == shownDepartment)
        .firstOrNull?['name'];
    final entries = store.rows('schedule_entries');
    final exams = store.rows('exams');
    final groups = myGroups(store);
    final log = AttendanceLog(widget.user.id);

    return Scaffold(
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
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            NavyHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'المواد الدراسية',
                              style: TextStyle(
                                color: gold,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'السنة ${_isOwner ? _year : claims.yearNumber}'
                              '${departmentName == null ? '' : ' • $departmentName'}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      HeaderActions(user: widget.user),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'ابحث عن مادة...',
                            hintStyle: const TextStyle(color: Colors.white60),
                            prefixIcon: const Icon(Icons.search, color: Colors.white70),
                            fillColor: Colors.white.withValues(alpha: 0.12),
                          ),
                          onChanged: (v) => setState(() => _query = v.trim()),
                        ),
                      ),
                      if (_isOwner) ...[
                        const SizedBox(width: 10),
                        IconButton.filled(
                          tooltip: 'تصفية',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _showFilters(departments),
                          icon: const Icon(Icons.tune),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentBar(
                    labels: const ['الفصل الأول', 'الفصل الثاني'],
                    selected: _semester - 1,
                    onSelected: (i) => setState(() => _semester = i + 1),
                  ),
                  const SizedBox(height: 12),
                  if (subjects.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('لا توجد مواد في هذا الفصل', textAlign: TextAlign.center),
                    ),
                  for (final s in subjects)
                    SubjectCard(
                      subject: s,
                      sessions: sessionsFor(entries, s['id'] as String, 'theory', groups),
                      exam: nextExam(
                        exams
                            .where((e) => e['subject_id'] == s['id'] && visibleFor(e, groups))
                            .toList(),
                        DateTime.now(),
                      ),
                      records: log.read(s['id'] as String).values,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SubjectScreen(user: widget.user, subjectId: s['id'] as String),
                        ),
                      ),
                      menu: _isOwner
                          ? PopupMenuButton<String>(
                              onSelected: (v) => v == 'edit' ? _edit(s) : _delete(s),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                                PopupMenuItem(value: 'delete', child: Text('حذف')),
                              ],
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
