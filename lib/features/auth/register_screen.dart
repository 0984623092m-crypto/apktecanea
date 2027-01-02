import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import 'auth_common.dart';
import 'auth_widgets.dart';

final _departmentsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(supabaseProvider).from('departments').select().order('id', ascending: true),
);

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  int? _department;
  int? _year;
  String? _gender;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _id, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // عند النجاح تتبدل الواجهة تلقائياً إلى شاشة انتظار الموافقة
      await ref
          .read(supabaseProvider)
          .auth
          .signUp(
            email: universityEmail(_id.text),
            password: _password.text,
            data: {
              'full_name': _name.text.trim(),
              'contact_email': _email.text.trim(),
              'gender': _gender,
              'department_id': _department,
              'year_number': _year,
            },
          );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authMessage(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final departments = ref.watch(_departmentsProvider);
    final theme = Theme.of(context);
    final hint = TextStyle(color: theme.hintColor, fontSize: 16);
    const gap = SizedBox(height: 18);
    return Scaffold(
      appBar: AppBar(title: const Text('حساب جديد')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                maxLength: 80,
                decoration: authDecoration(context, 'الاسم الثلاثي'),
                validator: (v) => (v?.trim().length ?? 0) >= 5 ? null : 'أدخل اسمك الثلاثي',
              ),
              gap,
              TextFormField(
                controller: _id,
                decoration: authDecoration(context, 'الرقم الجامعي'),
                validator: validateUniversityId,
              ),
              gap,
              TextFormField(
                controller: _email,
                maxLength: 120,
                keyboardType: TextInputType.emailAddress,
                decoration: authDecoration(context, 'البريد الإلكتروني'),
                validator: validateEmail,
              ),
              gap,
              departments.when(
                data: (list) => DropdownButtonFormField<int>(
                  decoration: authDecoration(context),
                  hint: Text('القسم', style: hint),
                  isExpanded: true,
                  items: [
                    for (final d in list)
                      DropdownMenuItem(value: d['id'] as int, child: Text(d['name'] as String)),
                  ],
                  onChanged: (v) => _department = v,
                  validator: (v) => v == null ? 'اختر القسم' : null,
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(_departmentsProvider),
                  child: const Text('تعذر تحميل الأقسام، أعد المحاولة'),
                ),
              ),
              gap,
              DropdownButtonFormField<int>(
                decoration: authDecoration(context),
                hint: Text('السنة', style: hint),
                isExpanded: true,
                items: [
                  for (var y = 1; y <= 5; y++) DropdownMenuItem(value: y, child: Text('السنة $y')),
                ],
                onChanged: (v) => _year = v,
                validator: (v) => v == null ? 'اختر السنة' : null,
              ),
              gap,
              FormField<String>(
                validator: (_) => _gender == null ? 'اختر الجنس' : null,
                builder: (field) => InputDecorator(
                  decoration: authDecoration(context).copyWith(
                    errorText: field.errorText,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  ),
                  child: RadioGroup<String>(
                    groupValue: _gender,
                    onChanged: (v) {
                      setState(() => _gender = v);
                      field.didChange(v);
                    },
                    child: Row(
                      children: [
                        Expanded(child: Text('الجنس', style: hint)),
                        const Radio<String>(value: 'male'),
                        const Text('ذكر'),
                        const SizedBox(width: 16),
                        const Radio<String>(value: 'female'),
                        const Text('أنثى'),
                      ],
                    ),
                  ),
                ),
              ),
              gap,
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: authDecoration(context, 'كلمة المرور'),
                validator: validatePassword,
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: authButtonStyle,
                onPressed: _busy || !departments.hasValue ? null : _submit,
                child: Text(_busy ? 'جارٍ الإنشاء…' : 'إنشاء الحساب'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
