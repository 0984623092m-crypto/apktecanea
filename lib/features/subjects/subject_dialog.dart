import 'package:flutter/material.dart';

/// إضافة مادة أو تعديل اسمها. تعيد الحقول أو null عند التراجع
Future<Map<String, dynamic>?> showSubjectDialog(
  BuildContext context, {
  Map<String, dynamic>? subject,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _SubjectDialog(subject),
  );
}

class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog(this.subject);

  final Map<String, dynamic>? subject;

  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final _name = TextEditingController(text: widget.subject?['name'] as String?);
  late final _code = TextEditingController(text: widget.subject?['code'] as String?);
  late int _semester = widget.subject?['semester'] as int? ?? 1;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.subject == null ? 'مادة جديدة' : 'تعديل المادة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'اسم المادة'),
          ),
          TextField(
            controller: _code,
            maxLength: 12,
            decoration: const InputDecoration(labelText: 'رمز المادة (اختياري)'),
          ),
          DropdownButtonFormField<int>(
            initialValue: _semester,
            decoration: const InputDecoration(labelText: 'الفصل'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('الأول')),
              DropdownMenuItem(value: 2, child: Text('الثاني')),
            ],
            onChanged: (v) => _semester = v!,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('تراجع')),
        TextButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isNotEmpty) {
              final code = _code.text.trim();
              Navigator.pop(context, {
                'name': name,
                'code': code.isEmpty ? null : code,
                'semester': _semester,
              });
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
