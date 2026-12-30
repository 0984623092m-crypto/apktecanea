import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/theme_mode.dart';
import '../../data/providers.dart';
import '../../data/version.dart';
import '../admin/approvals_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.user});

  final User user;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _status;
  String? _updateUrl;

  Claims get _claims => Claims.of(widget.user);

  String get _scope => '${widget.user.id}:${_claims.scope}';

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (Claims.of(old.user).scope != _claims.scope) _sync();
  }

  Future<void> _sync({bool force = false}) async {
    String? status;
    try {
      await ref.read(syncProvider).sync(_scope, force: force);
    } catch (e) {
      debugPrint('sync failed: $e');
      status = 'تعذرت المزامنة، تُعرض البيانات المحفوظة';
    }
    final update = await _findUpdate();
    if (mounted) {
      setState(() {
        _status = status;
        _updateUrl = update;
      });
    }
  }

  Future<String?> _findUpdate() async {
    final config = ref.read(storeProvider).rows('app_config').firstOrNull;
    if (config == null) return null;
    final current = (await PackageInfo.fromPlatform()).version;
    return isNewer(config['latest_apk_version'] as String, current)
        ? config['telegram_update_url'] as String?
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final status = Theme.of(context).extension<StatusColors>()!;
    final name = widget.user.userMetadata?['full_name'] as String? ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('الرئيسية'),
        actions: [
          IconButton(
            onPressed: () => signOut(ref),
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _sync(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('أهلاً $name', style: Theme.of(context).textTheme.titleLarge),
            if (_status != null) Text(_status!, style: TextStyle(color: status.warning)),
            const SizedBox(height: 12),
            if (_updateUrl != null)
              Card(
                child: ListTile(
                  leading: Icon(Icons.system_update, color: status.info),
                  title: const Text('يتوفر إصدار جديد'),
                  onTap: () =>
                      launchUrl(Uri.parse(_updateUrl!), mode: LaunchMode.externalApplication),
                ),
              ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book),
                title: const Text('موادك المحفوظة'),
                trailing: Text('${store.rows('subjects').length}'),
              ),
            ),
            if (_claims.canApprove)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.how_to_reg),
                  title: const Text('طلبات التسجيل'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ApprovalsScreen()),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Center(child: ThemeSwitcher()),
          ],
        ),
      ),
    );
  }
}
