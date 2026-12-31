import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/schedule_logic.dart';
import '../schedule/lecture_card.dart';

/// رأس الصفحة الكحلي، وبطاقة المحاضرة تمتد أسفله
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.name,
    required this.department,
    required this.now,
    required this.lecture,
    required this.subjectName,
    required this.hasAlerts,
    required this.onAccount,
    required this.onBell,
    required this.onLecture,
  });

  final String name;
  final String? department;
  final DateTime now;
  final Lecture? lecture;
  final String? subjectName;
  final bool hasAlerts;
  final VoidCallback onAccount;
  final VoidCallback onBell;
  final VoidCallback? onLecture;

  @override
  Widget build(BuildContext context) {
    final first = name.trim().split(' ').first;
    // "الحيوية" تظهر "حيوية" كما في التصميم
    final short = department?.replaceFirst(RegExp('^ال'), '');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 46,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
              child: const ColoredBox(
                color: navyDeep,
                child: Image(
                  image: AssetImage('assets/images/dna.jpg'),
                  fit: BoxFit.cover,
                  alignment: Alignment.topRight,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          short ?? 'الكلية',
                          style: const TextStyle(
                            color: gold,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _round(
                        tooltip: 'الإشعارات',
                        onTap: onBell,
                        child: Badge(
                          isLabelVisible: hasAlerts,
                          backgroundColor: gold,
                          smallSize: 9,
                          child: const Icon(Icons.notifications_none, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _round(
                        tooltip: 'حسابي',
                        onTap: onAccount,
                        ring: true,
                        child: const Icon(Icons.person, color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'أهلاً بك، ',
                          style: TextStyle(color: gold),
                        ),
                        TextSpan(text: first),
                      ],
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'كلية الهندسة التقنية${short == null ? '' : '، $short'}',
                    style: const TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  const SizedBox(height: 20),
                  _liveCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _round({
    required String tooltip,
    required VoidCallback onTap,
    required Widget child,
    bool ring = false,
  }) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.white.withValues(alpha: 0.10),
      shape: CircleBorder(side: ring ? const BorderSide(color: gold, width: 2) : BorderSide.none),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(dimension: 48, child: Center(child: child)),
      ),
    ),
  );

  Widget _liveCard() {
    final next = lecture;
    // المعروض محاضرة اليوم فقط، وإلا فقد انتهى الدوام
    final today = next != null && next.start.day == now.day ? next : null;
    final String badge;
    final String title;
    final String detail;
    if (today == null) {
      badge = 'انتهت محاضرات اليوم';
      title = 'لا محاضرات متبقية';
      detail = 'وقت راحة 🎉';
    } else {
      badge = today.ongoing ? 'جارية الآن' : 'المحاضرة القادمة';
      title = subjectName!;
      final room = today.entry['room_id'];
      detail =
          '${formatTime(today.entry['start_time'] as String)}${room == null ? '' : ' • $room'}';
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2233552), Color(0xF25A6478)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.55)),
        boxShadow: const [
          BoxShadow(color: Color(0x33081A31), blurRadius: 16, offset: Offset(0, 8)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: today == null ? null : onLecture,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _pill(Icons.check_circle, badge),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(detail, style: const TextStyle(color: gold)),
                    ],
                  ),
                ),
                _pill(Icons.calendar_month, dayNames[now.weekday % 7]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: gold.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: gold),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: Color(0xFFF3E2BC), fontSize: 13)),
      ],
    ),
  );
}
