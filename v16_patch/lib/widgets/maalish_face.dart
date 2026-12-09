import 'package:maalish_app/localization/app_language.dart';
import 'package:flutter/material.dart';

class MaalishFace extends StatelessWidget {
  final String expression;
  final double size;
  const MaalishFace({super.key, this.expression = 'neutral', this.size = 120});
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: tr(context, expression == 'comforting' ? 'معلش جنبك' : 'معلش سامعك'),
    child: Image.asset(
      'assets/branding/${['comforting', 'sad', 'worried', 'safety'].contains(expression)
          ? 'mascot-comforting'
          : expression == 'listening'
          ? 'mascot-listening'
          : 'maalish-mascot'}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * 3).ceil().clamp(192, 1024),
      errorBuilder: (context, error, stack) =>
          Icon(Icons.sentiment_satisfied_alt, size: size * .75),
    ),
  );
}
