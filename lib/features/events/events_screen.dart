import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../schedule/lecture_card.dart';

const _categories = {
  'lecture': 'محاضرة',
  'workshop': 'ورشة',
  'initiative': 'مبادرة',
  'activity': 'نشاط',
};

class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key, required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revisionProvider);
    final events = ref.watch(storeProvider).rows('events')
      ..sort((a, b) => (a['event_datetime'] as String).compareTo(b['event_datetime'] as String));
    return Scaffold(
      appBar: AppBar(title: const Text('الفعاليات')),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('لا توجد فعاليات حالياً', textAlign: TextAlign.center),
              ),
            for (final e in events)
              Card(
                child: ListTile(
                  title: Text(e['title'] as String),
                  subtitle: Text(
                    '${_categories[e['category']]} • '
                    '${formatDay(DateTime.parse(e['event_datetime'] as String).toLocal())}'
                    '${e['location_text'] == null ? '' : ' • ${e['location_text']}'}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
