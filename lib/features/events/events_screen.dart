import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/widgets/header_actions.dart';
import '../../core/widgets/navy_header.dart';
import '../../data/providers.dart';
import 'event_card.dart';

const _filters = {
  null: 'الكل',
  'lecture': 'محاضرات',
  'workshop': 'ورش عمل',
  'initiative': 'مبادرات',
  'activity': 'أنشطة',
};

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key, required this.user, required this.onRefresh});

  final User user;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String? _category;

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime at(Map<String, dynamic> e) => DateTime.parse(e['event_datetime'] as String).toLocal();
    final events =
        store
            .rows('events')
            .where(
              (e) => (_category == null || e['category'] == _category) && !at(e).isBefore(today),
            )
            .toList()
          ..sort((a, b) => at(a).compareTo(at(b)));
    final department =
        store
                .rows('departments')
                .where((d) => d['id'] == Claims.of(widget.user).departmentId)
                .firstOrNull?['name']
            as String?;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            NavyHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          department?.replaceFirst(RegExp('^ال'), '') ?? 'الكلية',
                          style: const TextStyle(
                            color: gold,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      HeaderActions(user: widget.user),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'الفعاليات',
                    style: TextStyle(color: gold, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'فعاليات الكلية المبادرات والأنشطة الطلابية',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters.entries)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _category = f.key),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _category == f.key
                                      ? gold
                                      : Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  f.value,
                                  style: TextStyle(
                                    color: _category == f.key ? navyDeep : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (events.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('لا توجد فعاليات قادمة', textAlign: TextAlign.center),
                    ),
                  for (final e in events)
                    EventCard(
                      event: e,
                      onRegister: e['action_url'] == null
                          ? null
                          : () => _open(e['action_url'] as String),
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
