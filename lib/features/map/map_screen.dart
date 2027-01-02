import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../core/widgets/header_actions.dart';
import '../../core/widgets/navy_header.dart';
import '../../data/providers.dart';
import 'floor_plan.dart';
import 'plan_view.dart';

const _places = ['مبنى الكلية', 'مرافق خارجية'];
const _floors = ['الطابق الأرضي', 'الطابق الأول', 'الطابق الثاني'];

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, required this.user});

  final User user;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  int _place = 0;
  int _floor = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final department =
        ref
                .watch(storeProvider)
                .rows('departments')
                .where((d) => d['id'] == Claims.of(widget.user).departmentId)
                .firstOrNull?['name']
            as String?;
    final short = department?.replaceFirst(RegExp('^ال'), '');
    final hasPlan = _place == 0 && _floor == 0;
    final missing = _query.isNotEmpty && !groundFloor.any((r) => r.label.contains(_query));

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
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
                            'مخطط الكلية',
                            style: TextStyle(
                              color: gold,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'كلية الهندسة التقنية${short == null ? '' : '، $short'}',
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    HeaderActions(user: widget.user),
                  ],
                ),
                const SizedBox(height: 18),
                _segments(_places, _place, (i) => _place = i),
                if (_place == 0) ...[
                  const SizedBox(height: 18),
                  _segments(_floors, _floor, (i) => _floor = i),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: hasPlan
                  ? [
                      TextField(
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: 'ابحث عن قاعة، مدرج أو مكتب...',
                          errorText: missing ? 'لا يوجد مكان بهذا الاسم' : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      PlanView(rooms: groundFloor, query: _query),
                      const SizedBox(height: 8),
                      _legend(),
                      const SizedBox(height: 8),
                      _location(),
                    ]
                  : const [Card(child: ListTile(title: Text('المخطط غير متوفر بعد')))],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segments(List<String> labels, int selected, void Function(int) pick) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => pick(i)),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: i == selected ? gold : Colors.transparent,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: i == selected ? navyDeep : Colors.white,
                    fontWeight: i == selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _legend() => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        runSpacing: 6,
        children: [
          for (final kind in RoomKind.values)
            FractionallySizedBox(
              widthFactor: 0.5,
              child: Row(
                children: [
                  Icon(Icons.circle, size: 12, color: kind.color),
                  const SizedBox(width: 6),
                  Expanded(child: Text(kind.title, style: const TextStyle(fontSize: 12))),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  // مسافات تقريبية منقولة من التصميم، تُعدَّل بعد قياسها
  Widget _location() => const Card(
    child: ListTile(
      leading: Icon(Icons.location_on_outlined),
      title: Text('الموقع الحالي: المدخل الرئيسي'),
      subtitle: Text('المدرج (1) • 25م  |  قاعة (10) • 40م  |  شؤون الطلاب • 15م'),
    ),
  );
}
