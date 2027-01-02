import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../theme.dart';

/// صورة رأس كل قسم حسب رقمه، ومن لا صورة له تظهر له صورة DNA
const _departmentImages = {2: 'assets/images/leaf.jpg', 3: 'assets/images/wheat.jpg'};

/// خلفية الرأس الكحلية بصورة القسم
class NavyHeader extends ConsumerWidget {
  const NavyHeader({super.key, required this.child, this.overhang = 0});

  final Widget child;

  /// مقدار خروج أسفل المحتوى عن الخلفية
  final double overhang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(supabaseProvider).auth.currentUser;
    final department = user == null ? null : Claims.of(user).departmentId;
    final image = _departmentImages[department] ?? 'assets/images/dna.jpg';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: overhang,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
              child: ColoredBox(
                color: navyDeep,
                child: Image(
                  image: AssetImage(image),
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
