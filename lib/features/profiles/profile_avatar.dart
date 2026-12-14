import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/khatty_theme.dart';

/// Character avatars a profile can choose from (Profile.avatar is an index).
/// The first four match the Khatty Figma characters: Bear, Fox, Frog, Cat.
const profileAvatars = <(String, Color)>[
  ('Bear', Color(0xFF2F73DA)),
  ('Fox', Color(0xFFF0993A)),
  ('Frog', Color(0xFF2FB67C)),
  ('Cat', Color(0xFF8056E0)),
  ('Bunny', Color(0xFFD4537E)),
  ('Panda', Color(0xFF1F3A5F)),
  ('Chick', Color(0xFFEAB308)),
  ('Koala', Color(0xFF5A6B7D)),
];

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.avatar,
    this.size = 48,
    this.selected = false,
    this.showRing = false,
  });

  final int avatar;
  final double size;
  final bool selected;
  final bool showRing;

  @override
  Widget build(BuildContext context) {
    final idx = avatar % profileAvatars.length;
    final accent = profileAvatars[idx].$2;
    final ringed = selected || showRing;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ringed
            ? Border.all(
                color: selected ? KhattyColors.primary : accent,
                width: math.max(2.5, size * 0.055),
              )
            : null,
      ),
      child: ClipOval(
        child: CustomPaint(
          size: Size.square(size),
          painter: _AnimalAvatarPainter(idx),
        ),
      ),
    );
  }
}

class _AnimalAvatarPainter extends CustomPainter {
  _AnimalAvatarPainter(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    switch (index % 4) {
      case 0:
        _paintBear(canvas, w, h, cx, cy);
      case 1:
        _paintFox(canvas, w, h, cx, cy);
      case 2:
        _paintFrog(canvas, w, h, cx, cy);
      default:
        _paintCat(canvas, w, h, cx, cy);
    }
  }

  void _paintBear(Canvas canvas, double w, double h, double cx, double cy) {
    // Soft sky background
    canvas.drawRect(
      Offset.zero & Size(w, h),
      Paint()..color = const Color(0xFFD9EEFF),
    );
    const fur = Color(0xFF8CC4F5);
    const innerEar = Color(0xFFBEE0FC);
    // Ears
    for (final dx in [-0.27, 0.27]) {
      canvas.drawCircle(
        Offset(cx + w * dx, cy - h * 0.24),
        w * 0.14,
        Paint()..color = fur,
      );
      canvas.drawCircle(
        Offset(cx + w * dx, cy - h * 0.24),
        w * 0.075,
        Paint()..color = innerEar,
      );
    }
    // Head
    canvas.drawCircle(
      Offset(cx, cy + h * 0.04),
      w * 0.36,
      Paint()..color = fur,
    );
    // Muzzle
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.14),
        width: w * 0.34,
        height: h * 0.24,
      ),
      Paint()..color = Colors.white,
    );
    _paintEyesCheeksSmile(canvas, w, h, cx, cy, eyeY: 0.01, cheekY: 0.11);
  }

  void _paintFox(Canvas canvas, double w, double h, double cx, double cy) {
    canvas.drawRect(
      Offset.zero & Size(w, h),
      Paint()..color = const Color(0xFFFFE8D6),
    );
    const fur = Color(0xFFF39C52);
    // Pointed ears
    for (final sign in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(cx + sign * w * 0.08, cy - h * 0.18)
        ..lineTo(cx + sign * w * 0.34, cy - h * 0.36)
        ..lineTo(cx + sign * w * 0.34, cy - h * 0.04)
        ..close();
      canvas.drawPath(ear, Paint()..color = fur);
      final inner = Path()
        ..moveTo(cx + sign * w * 0.14, cy - h * 0.18)
        ..lineTo(cx + sign * w * 0.30, cy - h * 0.29)
        ..lineTo(cx + sign * w * 0.29, cy - h * 0.09)
        ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFFFFD8BA));
    }
    // Head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.06),
        width: w * 0.72,
        height: h * 0.62,
      ),
      Paint()..color = fur,
    );
    // White lower cheeks
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.18),
        width: w * 0.56,
        height: h * 0.34,
      ),
      Paint()..color = Colors.white,
    );
    _paintEyesCheeksSmile(canvas, w, h, cx, cy, eyeY: 0.02, cheekY: 0.12);
  }

  void _paintFrog(Canvas canvas, double w, double h, double cx, double cy) {
    canvas.drawRect(
      Offset.zero & Size(w, h),
      Paint()..color = const Color(0xFFDDF7E8),
    );
    const green = Color(0xFF6BC995);
    // Eye bumps
    for (final dx in [-0.21, 0.21]) {
      canvas.drawCircle(
        Offset(cx + w * dx, cy - h * 0.18),
        w * 0.15,
        Paint()..color = green,
      );
    }
    // Head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.06),
        width: w * 0.72,
        height: h * 0.54,
      ),
      Paint()..color = green,
    );
    // Belly/chin highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.16),
        width: w * 0.50,
        height: h * 0.26,
      ),
      Paint()..color = const Color(0xFFAEE8C6),
    );
    // Eyes on bumps
    for (final dx in [-0.21, 0.21]) {
      canvas.drawCircle(
        Offset(cx + w * dx, cy - h * 0.16),
        w * 0.065,
        Paint()..color = const Color(0xFF1F3A5F),
      );
      canvas.drawCircle(
        Offset(cx + w * dx - w * 0.02, cy - h * 0.18),
        w * 0.022,
        Paint()..color = Colors.white,
      );
    }
    // Cheeks
    for (final dx in [-0.23, 0.23]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + w * dx, cy + h * 0.08),
          width: w * 0.13,
          height: h * 0.08,
        ),
        Paint()..color = const Color(0xFFF5A3A3),
      );
    }
    // Wide smile
    final smile = Path()
      ..moveTo(cx - w * 0.14, cy + h * 0.09)
      ..quadraticBezierTo(cx, cy + h * 0.22, cx + w * 0.14, cy + h * 0.09);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF1F3A5F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintCat(Canvas canvas, double w, double h, double cx, double cy) {
    canvas.drawRect(
      Offset.zero & Size(w, h),
      Paint()..color = const Color(0xFFEFE6FD),
    );
    const fur = Color(0xFFB59CF0);
    // Pointed ears
    for (final sign in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(cx + sign * w * 0.09, cy - h * 0.18)
        ..lineTo(cx + sign * w * 0.32, cy - h * 0.36)
        ..lineTo(cx + sign * w * 0.33, cy - h * 0.05)
        ..close();
      canvas.drawPath(ear, Paint()..color = fur);
      final inner = Path()
        ..moveTo(cx + sign * w * 0.14, cy - h * 0.18)
        ..lineTo(cx + sign * w * 0.28, cy - h * 0.29)
        ..lineTo(cx + sign * w * 0.28, cy - h * 0.10)
        ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFFE2D4FC));
    }
    // Head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.06),
        width: w * 0.70,
        height: h * 0.60,
      ),
      Paint()..color = fur,
    );
    // Muzzle
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.15),
        width: w * 0.32,
        height: h * 0.20,
      ),
      Paint()..color = const Color(0xFFF7F2FF),
    );
    // Whiskers
    final whisker = Paint()
      ..color = const Color(0xFF1F3A5F)
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;
    for (final sign in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(cx + sign * w * 0.22, cy + h * 0.10),
        Offset(cx + sign * w * 0.38, cy + h * 0.08),
        whisker,
      );
      canvas.drawLine(
        Offset(cx + sign * w * 0.22, cy + h * 0.15),
        Offset(cx + sign * w * 0.38, cy + h * 0.17),
        whisker,
      );
    }
    _paintEyesCheeksSmile(canvas, w, h, cx, cy, eyeY: 0.01, cheekY: 0.12);
  }

  void _paintEyesCheeksSmile(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double cy, {
    required double eyeY,
    required double cheekY,
  }) {
    const ink = Color(0xFF1F3A5F);
    // Eyes
    for (final dx in [-0.15, 0.15]) {
      canvas.drawCircle(
        Offset(cx + w * dx, cy + h * eyeY),
        w * 0.055,
        Paint()..color = ink,
      );
      canvas.drawCircle(
        Offset(cx + w * dx - w * 0.018, cy + h * eyeY - h * 0.018),
        w * 0.02,
        Paint()..color = Colors.white,
      );
    }
    // Rosy cheeks
    for (final dx in [-0.24, 0.24]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + w * dx, cy + h * cheekY),
          width: w * 0.12,
          height: h * 0.075,
        ),
        Paint()..color = const Color(0xFFF59E9E),
      );
    }
    // Nose
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.10),
        width: w * 0.11,
        height: h * 0.075,
      ),
      Paint()..color = ink,
    );
    // Smile
    final smile = Path()
      ..moveTo(cx - w * 0.08, cy + h * 0.16)
      ..quadraticBezierTo(cx, cy + h * 0.23, cx + w * 0.08, cy + h * 0.16);
    canvas.drawPath(
      smile,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.038
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_AnimalAvatarPainter old) => old.index != index;
}
