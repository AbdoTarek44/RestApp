import 'dart:math' as math;

import 'package:flutter/material.dart';

class AvatarChoice {
  final String id, name, kind;
  final Color background, skin, accent;
  const AvatarChoice(
    this.id,
    this.name,
    this.kind,
    this.background,
    this.skin,
    this.accent,
  );
}

const avatarChoices = [
  AvatarChoice(
    'youssef',
    'يوسف',
    'boy',
    Color(0xFFDCECF4),
    Color(0xFFDB9D72),
    Color(0xFF416EAA),
  ),
  AvatarChoice(
    'adam',
    'آدم',
    'curly',
    Color(0xFFFFE5B4),
    Color(0xFF9C6048),
    Color(0xFFF1AE37),
  ),
  AvatarChoice(
    'omar',
    'عمر',
    'cap',
    Color(0xFFD9EEE5),
    Color(0xFFF1BB91),
    Color(0xFF2E917E),
  ),
  AvatarChoice(
    'salma',
    'سلمى',
    'long',
    Color(0xFFF6DCE6),
    Color(0xFFB87F61),
    Color(0xFFBA5C86),
  ),
  AvatarChoice(
    'nour',
    'نور',
    'hijab',
    Color(0xFFDCEEEB),
    Color(0xFFE3AC85),
    Color(0xFF397E83),
  ),
  AvatarChoice(
    'laila',
    'ليلى',
    'curls',
    Color(0xFFE8DEF5),
    Color(0xFF754B39),
    Color(0xFF8E6BB3),
  ),
  AvatarChoice(
    'lolo',
    'لولو',
    'cat',
    Color(0xFFFFEDC4),
    Color(0xFFF2C381),
    Color(0xFFDD9752),
  ),
  AvatarChoice(
    'bebo',
    'بيبو',
    'robot',
    Color(0xFFDFE9F2),
    Color(0xFFF4CA67),
    Color(0xFF526A99),
  ),
  AvatarChoice(
    'zizo',
    'زيزو',
    'alien',
    Color(0xFFE8E1F4),
    Color(0xFFB9A4DE),
    Color(0xFF6A598F),
  ),
];
AvatarChoice avatarById(String id) => avatarChoices.firstWhere(
  (choice) => choice.id == id,
  orElse: () => avatarChoices.first,
);

class AvatarFace extends StatelessWidget {
  final String id;
  final double size;
  const AvatarFace({super.key, required this.id, this.size = 90});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'شخصية ${avatarById(id).name}',
    image: true,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _AvatarPainter(avatarById(id))),
    ),
  );
}

class _AvatarPainter extends CustomPainter {
  final AvatarChoice avatar;
  _AvatarPainter(this.avatar);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    final ink = const Color(0xFF18344A), hair = const Color(0xFF342C35);
    void oval(Rect rect, Color color) =>
        canvas.drawOval(rect, Paint()..color = color);
    void circle(double x, double y, double radius, Color color) =>
        canvas.drawCircle(Offset(x, y), radius, Paint()..color = color);
    void line(Offset from, Offset to, Color color, double width) =>
        canvas.drawLine(
          from,
          to,
          Paint()
            ..color = color
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round,
        );
    circle(100, 100, 100, avatar.background);
    for (var i = 0; i < 5; i++) {
      final angle = i * 1.25;
      circle(
        100 + 78 * math.cos(angle),
        100 + 78 * math.sin(angle),
        3,
        Colors.white.withValues(alpha: .7),
      );
    }
    canvas.save();
    canvas.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, 200, 200)));
    oval(const Rect.fromLTWH(35, 151, 130, 100), avatar.accent);
    if (avatar.kind == 'robot') {
      line(const Offset(100, 48), const Offset(100, 31), ink, 5);
      circle(100, 27, 7, avatar.accent);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(42, 51, 116, 102),
          const Radius.circular(26),
        ),
        Paint()..color = avatar.skin,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(58, 75, 84, 40),
          const Radius.circular(15),
        ),
        Paint()..color = ink,
      );
      circle(80, 94, 7, Colors.white);
      circle(120, 94, 7, Colors.white);
      for (var i = 0; i < 3; i++)
        line(Offset(85 + i * 15, 133), Offset(85 + i * 15, 138), ink, 4);
    } else {
      if (['long', 'curls', 'hijab'].contains(avatar.kind))
        oval(
          const Rect.fromLTWH(39, 39, 122, 146),
          avatar.kind == 'hijab' ? avatar.accent : hair,
        );
      if (avatar.kind == 'cat') {
        canvas.drawPath(
          Path()
            ..moveTo(47, 78)
            ..lineTo(43, 24)
            ..lineTo(85, 58)
            ..close(),
          Paint()..color = avatar.skin,
        );
        canvas.drawPath(
          Path()
            ..moveTo(153, 78)
            ..lineTo(157, 24)
            ..lineTo(115, 58)
            ..close(),
          Paint()..color = avatar.skin,
        );
        canvas.drawPath(
          Path()
            ..moveTo(53, 63)
            ..lineTo(51, 39)
            ..lineTo(70, 59)
            ..close(),
          Paint()..color = const Color(0xFFE69F9E),
        );
        canvas.drawPath(
          Path()
            ..moveTo(147, 63)
            ..lineTo(149, 39)
            ..lineTo(130, 59)
            ..close(),
          Paint()..color = const Color(0xFFE69F9E),
        );
      }
      if (avatar.kind == 'alien') {
        line(const Offset(71, 57), const Offset(61, 31), avatar.skin, 8);
        line(const Offset(129, 57), const Offset(139, 31), avatar.skin, 8);
        circle(59, 27, 9, avatar.accent);
        circle(141, 27, 9, avatar.accent);
      }
      circle(48, 104, 11, avatar.skin);
      circle(152, 104, 11, avatar.skin);
      oval(const Rect.fromLTWH(47, 48, 106, 116), avatar.skin);
      if (['boy', 'curly', 'cap', 'long', 'curls'].contains(avatar.kind)) {
        canvas.drawPath(
          Path()
            ..moveTo(46, 94)
            ..quadraticBezierTo(35, 33, 97, 38)
            ..quadraticBezierTo(157, 29, 155, 92)
            ..lineTo(135, 70)
            ..quadraticBezierTo(110, 85, 80, 63)
            ..lineTo(48, 97)
            ..close(),
          Paint()..color = hair,
        );
      }
      if (['curly', 'curls'].contains(avatar.kind)) {
        for (var i = 0; i < 6; i++)
          circle(52 + i * 19, 55 + (i % 2) * 7, 16, hair);
      }
      if (avatar.kind == 'cap') {
        canvas.drawPath(
          Path()
            ..moveTo(45, 70)
            ..quadraticBezierTo(48, 27, 105, 33)
            ..quadraticBezierTo(151, 34, 152, 74)
            ..close(),
          Paint()..color = avatar.accent,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(76, 66, 93, 13),
            const Radius.circular(6),
          ),
          Paint()..color = avatar.accent,
        );
      }
      if (avatar.kind == 'hijab') {
        canvas.drawPath(
          Path()
            ..moveTo(45, 112)
            ..quadraticBezierTo(32, 37, 100, 37)
            ..quadraticBezierTo(166, 38, 155, 118)
            ..lineTo(140, 83)
            ..quadraticBezierTo(97, 77, 80, 57)
            ..quadraticBezierTo(55, 74, 57, 116)
            ..close(),
          Paint()..color = avatar.accent,
        );
        canvas.drawPath(
          Path()
            ..moveTo(53, 144)
            ..quadraticBezierTo(100, 183, 149, 144)
            ..lineTo(160, 182)
            ..lineTo(42, 182)
            ..close(),
          Paint()..color = avatar.accent,
        );
      }
      circle(79, 107, 5, ink);
      circle(121, 107, 5, ink);
      circle(77, 105, 1.5, Colors.white);
      circle(119, 105, 1.5, Colors.white);
      oval(
        const Rect.fromLTWH(60, 120, 18, 8),
        const Color(0xFFE89083).withValues(alpha: .5),
      );
      oval(
        const Rect.fromLTWH(122, 120, 18, 8),
        const Color(0xFFE89083).withValues(alpha: .5),
      );
      canvas.drawArc(
        const Rect.fromLTWH(87, 120, 26, 22),
        .15,
        math.pi - .3,
        false,
        Paint()
          ..color = ink
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      if (avatar.kind == 'cat') {
        oval(const Rect.fromLTWH(95, 118, 10, 7), avatar.accent);
        for (var i = 0; i < 2; i++) {
          line(Offset(55, 121 + i * 9), Offset(36, 117 + i * 15), ink, 2);
          line(Offset(145, 121 + i * 9), Offset(164, 117 + i * 15), ink, 2);
        }
      }
      if (avatar.kind == 'boy') {
        canvas.drawArc(
          const Rect.fromLTWH(40, 46, 120, 115),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = avatar.accent
            ..strokeWidth = 6
            ..style = PaintingStyle.stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(38, 91, 16, 30),
            const Radius.circular(7),
          ),
          Paint()..color = avatar.accent,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(146, 91, 16, 30),
            const Radius.circular(7),
          ),
          Paint()..color = avatar.accent,
        );
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvatarPainter oldDelegate) =>
      oldDelegate.avatar.id != avatar.id;
}
