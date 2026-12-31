import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/providers.dart';
import '../subjects/subjects_screen.dart';
import 'home_screen.dart';

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key, required this.user});

  final User user;

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _tab = 0;
  bool _syncFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(Shell old) {
    super.didUpdateWidget(old);
    if (Claims.of(old.user).scope != Claims.of(widget.user).scope) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  Future<void> _sync({bool force = false}) async {
    final ok = await runSync(ref, widget.user, force: force);
    if (mounted) setState(() => _syncFailed = !ok);
  }

  @override
  Widget build(BuildContext context) {
    Future<void> refresh() => _sync(force: true);
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(user: widget.user, syncFailed: _syncFailed, onRefresh: refresh),
          SubjectsScreen(user: widget.user, onRefresh: refresh),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'المواد'),
        ],
      ),
    );
  }
}
