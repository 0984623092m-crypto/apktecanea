import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// خلفية الرأس الكحلية بصورة DNA
class NavyHeader extends StatelessWidget {
  const NavyHeader({super.key, required this.child, this.overhang = 0});

  final Widget child;

  /// مقدار خروج أسفل المحتوى عن الخلفية
  final double overhang;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: overhang,
            child: const ClipRRect(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
              child: ColoredBox(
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
              padding: EdgeInsets.fromLTRB(22, 14, 22, overhang > 0 ? 0 : 16),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
