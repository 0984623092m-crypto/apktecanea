import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// أنواع الأماكن وألوانها في المفتاح
enum RoomKind {
  hall('القاعات والمدرجات', Color(0xFF1E7A63)),
  office('المكاتب الإدارية', Color(0xFFB58A45)),
  lab('المختبرات والخدمات', Color(0xFF6B4A8E)),
  facility('المرافق ودورات المياه', Color(0xFF47607D));

  const RoomKind(this.title, this.color);

  final String title;
  final Color color;
}

class Room {
  const Room(this.kind, this.points, [this.label = '', this.angle = 0]);

  final RoomKind kind;

  /// أركان الغرفة على لوحة قياسها planSize
  final List<(double, double)> points;
  final String label;
  final double angle;
}

const planSize = Size(1320, 600);

const _outline = [
  (190.0, 190.0),
  (560.0, 190.0),
  (560.0, 38.0),
  (783.0, 38.0),
  (783.0, 250.0),
  (1297.0, 250.0),
  (1297.0, 495.0),
  (562.0, 495.0),
  (562.0, 450.0),
  (360.0, 450.0),
  (237.0, 572.0),
  (22.0, 365.0),
];

List<(double, double)> _box(double l, double t, double r, double b) => [
  (l, t),
  (r, t),
  (r, b),
  (l, b),
];

// الأسماء والأرقام مؤقتة إلى أن تُعتمد من مخطط الكلية الرسمي
final groundFloor = <Room>[
  Room(RoomKind.office, [(196, 206), (236, 206), (236, 318), (214, 318), (156, 260)], 'مكتب', .78),
  Room(RoomKind.office, [(152, 264), (210, 320), (170, 362), (110, 306)], 'مكتب', .78),
  Room(RoomKind.office, [(104, 312), (164, 368), (108, 425), (46, 367)], 'مكتب', .78),
  Room(RoomKind.office, [(138, 446), (186, 400), (298, 510), (250, 556)], 'مكتب', .78),
  Room(RoomKind.facility, [(228, 410), (274, 366), (358, 448), (312, 494)]),
  Room(RoomKind.facility, _box(240, 206, 300, 316), 'NC'),
  Room(RoomKind.facility, _box(306, 206, 364, 316), 'PC'),
  Room(RoomKind.hall, _box(370, 206, 464, 316), 'قاعة (1)'),
  Room(RoomKind.hall, _box(468, 206, 564, 316), 'قاعة (2)'),
  Room(RoomKind.hall, _box(573, 48, 770, 216), 'المدرج (1)'),
  Room(RoomKind.lab, _box(574, 222, 632, 320), 'مخبر'),
  Room(RoomKind.lab, _box(712, 222, 768, 320), 'مخبر'),
  Room(RoomKind.hall, _box(772, 266, 938, 362), 'قاعة (3)'),
  Room(RoomKind.hall, _box(944, 266, 1044, 362), 'قاعة (4)'),
  Room(RoomKind.hall, _box(1048, 266, 1152, 362), 'قاعة (5)'),
  Room(RoomKind.facility, _box(1158, 266, 1216, 362), 'NC'),
  Room(RoomKind.facility, _box(1221, 266, 1281, 362), 'PC'),
  for (var i = 0; i < 4; i++)
    Room(RoomKind.facility, _box(368.0 + i * 52, 360, 416.0 + i * 52, 436)),
  for (var i = 0; i < 4; i++)
    Room(RoomKind.facility, _box(576.0 + i * 48, 405, 620.0 + i * 48, 482)),
  Room(RoomKind.facility, _box(770, 405, 862, 482)),
  for (var i = 0; i < 9; i++)
    Room(RoomKind.facility, _box(866.0 + i * 47, 405, 909.0 + i * 47, 482)),
];

class FloorPlanPainter extends CustomPainter {
  const FloorPlanPainter(this.rooms, this.query);

  final List<Room> rooms;
  final String query;

  Path _path(List<(double, double)> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / planSize.width, size.height / planSize.height);
    canvas.drawPath(_path(_outline), Paint()..color = const Color(0xFF1B2E4B));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white38;
    for (final room in rooms) {
      final path = _path(room.points);
      canvas.drawPath(path, Paint()..color = room.kind.color);
      final found = query.isNotEmpty && room.label.contains(query);
      canvas.drawPath(
        path,
        found
            ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 8
                ..color = gold)
            : edge,
      );
      if (room.label.isEmpty) continue;
      final text = TextPainter(
        text: TextSpan(
          text: room.label,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 22, color: Colors.white),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout();
      final center = path.getBounds().center;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(room.angle);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(FloorPlanPainter old) => old.query != query || old.rooms != rooms;
}
