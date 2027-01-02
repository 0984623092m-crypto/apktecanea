import 'package:flutter/material.dart';

import 'floor_plan.dart';

/// المخطط مع التكبير والتصغير وإعادة التوسيط
class PlanView extends StatefulWidget {
  const PlanView({super.key, required this.rooms, required this.query});

  final List<Room> rooms;
  final String query;

  @override
  State<PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<PlanView> {
  final _view = TransformationController();

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  /// تكبير حول مركز المربع دون الخروج عن حدوده
  void _zoom(double factor, Size size) {
    final old = _view.value.getMaxScaleOnAxis();
    final scale = (old * factor).clamp(1.0, 5.0);
    final moved = _view.value.getTranslation();
    double shift(double from, double length) =>
        (length / 2 - (length / 2 - from) * scale / old).clamp(length * (1 - scale), 0.0);
    _view.value = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(shift(moved.x, size.width), shift(moved.y, size.height), 0);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).brightness == Brightness.light ? const Color(0xFFFAF5EE) : null,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 250,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return Stack(
              children: [
                InteractiveViewer(
                  transformationController: _view,
                  minScale: 1,
                  maxScale: 5,
                  child: SizedBox.fromSize(
                    size: size,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: planSize.aspectRatio,
                        child: CustomPaint(painter: FloorPlanPainter(widget.rooms, widget.query)),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Column(
                    children: [
                      _button(Icons.add, 'تكبير', () => _zoom(1.4, size)),
                      _button(Icons.remove, 'تصغير', () => _zoom(1 / 1.4, size)),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: _button(
                    Icons.my_location,
                    'إعادة التوسيط',
                    () => _view.value = Matrix4.identity(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _button(IconData icon, String tooltip, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: IconButton.filledTonal(onPressed: onTap, tooltip: tooltip, icon: Icon(icon, size: 20)),
  );
}
