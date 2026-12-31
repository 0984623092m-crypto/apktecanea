import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/file_store.dart';
import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import 'attendance_card.dart';
import 'pdf_screen.dart';

const _sections = {
  'exams': 'الدورات',
  'practical': 'العملي والمخابر',
  'theory': 'النظري والملخصات',
};

class SubjectScreen extends ConsumerStatefulWidget {
  const SubjectScreen({super.key, required this.user, required this.subjectId});

  final User user;
  final String subjectId;

  @override
  ConsumerState<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends ConsumerState<SubjectScreen> {
  bool _showAll = false;
  final _progress = <String, double>{};

  @override
  void initState() {
    super.initState();
    // عند الدخول الأول تظهر قائمة الفئات تلقائياً
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = ref.read(storeProvider);
      if (mounted && _groups().isNotEmpty && !myGroups(store).containsKey(widget.subjectId)) {
        _pickGroup();
      }
    });
  }

  List<Item> _groups() =>
      ref
          .read(storeProvider)
          .rows('subject_groups')
          .where((g) => g['subject_id'] == widget.subjectId)
          .toList()
        ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  Future<void> _pickGroup() async {
    final messenger = ScaffoldMessenger.of(context);
    final client = ref.read(supabaseProvider);
    final store = ref.read(storeProvider);
    final revision = ref.read(revisionProvider.notifier);
    final groupId = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('اختر فئتك في هذه المادة')),
            for (final g in _groups())
              ListTile(
                title: Text(g['name'] as String),
                onTap: () => Navigator.pop(context, g['id'] as String),
              ),
          ],
        ),
      ),
    );
    if (groupId == null) return;
    try {
      final row = await client
          .from('student_subject_groups')
          .upsert({
            'user_id': widget.user.id,
            'subject_id': widget.subjectId,
            'group_id': groupId,
          }, onConflict: 'user_id,subject_id')
          .select()
          .single();
      await store.write('student_subject_groups', upserts: {widget.subjectId: row});
      revision.bump();
    } catch (e) {
      debugPrint('group change failed: $e');
      messenger.showSnackBar(const SnackBar(content: Text('اختيار الفئة يحتاج إلى الإنترنت')));
    }
  }

  Future<bool> _download(FileStore files, Item file) async {
    final id = file['id'] as String;
    if (_progress.containsKey(id)) return false;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _progress[id] = 0);
    try {
      await files.download(
        file,
        onProgress: (p) {
          if (mounted) setState(() => _progress[id] = p);
        },
      );
      return true;
    } catch (e) {
      debugPrint('download failed: $e');
      messenger.showSnackBar(SnackBar(content: Text('تعذر تحميل "${file['title']}"')));
      return false;
    } finally {
      if (mounted) setState(() => _progress.remove(id));
    }
  }

  Future<void> _open(FileStore files, Item file) async {
    if (!files.local(file).existsSync() && !await _download(files, file)) return;
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfScreen(
          path: files.local(file).path,
          title: file['title'] as String,
          fileId: file['id'] as String,
        ),
      ),
    );
  }

  Future<void> _downloadAll(FileStore files, List<Item> list) async {
    for (final file in list) {
      if (!mounted) return;
      if (!files.local(file).existsSync()) await _download(files, file);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final files = ref.watch(fileStoreProvider).value;
    final subject = store.rows('subjects').where((s) => s['id'] == widget.subjectId).firstOrNull;
    if (subject == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('المادة غير متوفرة')),
      );
    }
    final mine = myGroups(store)[widget.subjectId];
    final groups = _groups();
    final groupName = groups.where((g) => g['id'] == mine).firstOrNull?['name'] as String?;
    final all = store.rows('files').where((f) => f['subject_id'] == widget.subjectId).toList();

    // ملفات فئتي أولاً ثم العامة، وفئات الآخرين عند الطلب
    int rank(Item f) {
      final targets = f['target_group_ids'] as List?;
      if (targets == null) return 1;
      return targets.contains(mine) ? 0 : 2;
    }

    final shown = all.where((f) => _showAll || visibleFor(f, myGroups(store))).toList()
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0
            ? byRank
            : (a['created_at'] as String).compareTo(b['created_at'] as String);
      });

    return DefaultTabController(
      length: _sections.length,
      initialIndex: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(subject['name'] as String),
          actions: [
            if (files != null)
              IconButton(
                tooltip: 'تحميل المادة كاملة',
                icon: const Icon(Icons.download_for_offline),
                onPressed: () => _downloadAll(files, shown),
              ),
          ],
          bottom: TabBar(tabs: [for (final t in _sections.values) Tab(text: t)]),
        ),
        body: Column(
          children: [
            if (groups.isNotEmpty) ...[
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text('فئتك: ${groupName ?? 'لم تختر بعد'}'),
                onTap: _pickGroup,
              ),
              SwitchListTile(
                title: const Text('عرض ملفات الفئات الأخرى'),
                value: _showAll,
                onChanged: (v) => setState(() => _showAll = v),
              ),
            ],
            Expanded(
              child: TabBarView(
                children: [
                  for (final section in _sections.keys)
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        if (section == 'practical')
                          AttendanceCard(userId: widget.user.id, subject: subject),
                        if (!shown.any((f) => f['section'] == section))
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('لا توجد ملفات', textAlign: TextAlign.center),
                          ),
                        if (files != null)
                          for (final f in shown.where((f) => f['section'] == section))
                            _fileTile(files, f),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fileTile(FileStore files, Item file) {
    final progress = _progress[file['id']];
    final saved = files.local(file).existsSync();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf),
        title: Text(file['title'] as String),
        subtitle: progress != null
            ? LinearProgressIndicator(value: progress == 0 ? null : progress)
            : Text('${file['size_mb']} MB${saved ? ' • متاح دون إنترنت' : ''}'),
        onTap: () => _open(files, file),
        trailing: IconButton(
          tooltip: saved ? 'حذف النسخة المحفوظة' : 'تحميل',
          icon: Icon(saved ? Icons.delete_outline : Icons.download),
          onPressed: progress != null
              ? null
              : () async {
                  if (saved) {
                    await files.remove(file);
                    if (mounted) setState(() {});
                  } else {
                    await _download(files, file);
                  }
                },
        ),
      ),
    );
  }
}
