import 'package:maalish_app/localization/app_language.dart';
import 'package:flutter/material.dart';

class AvatarChoice {
  final String id, name, tier, metric;
  final int threshold;
  const AvatarChoice(
    this.id,
    this.name,
    this.tier,
    this.metric,
    this.threshold,
  );
}

const avatarChoices = [
  AvatarChoice("zoombo", "زومبو", "starter", "", 0),
  AvatarChoice("fizzo", "فِزّو", "starter", "", 0),
  AvatarChoice("karkoush", "كركوش", "starter", "", 0),
  AvatarChoice("nibbo", "نِبّو", "starter", "", 0),
  AvatarChoice("balbooz", "بلبوز", "starter", "", 0),
  AvatarChoice("zigzo", "زِغزو", "starter", "", 0),
  AvatarChoice("farfoush", "فرفوش", "starter", "", 0),
  AvatarChoice("kozmo", "كوزمو", "starter", "", 0),
  AvatarChoice("tiktik", "طِقطِق", "starter", "", 0),
  AvatarChoice("boomba", "بومبا", "starter", "", 0),
  AvatarChoice("shoshox", "شوشوكس", "starter", "", 0),
  AvatarChoice("lolex", "لولِكس", "starter", "", 0),
  AvatarChoice("wedan", "ودّان وبس", "reward", "completed", 1),
  AvatarChoice("penguin", "دراما بطريق", "reward", "completed", 3),
  AvatarChoice("raghay", "رغّاي المجرة", "reward", "completed", 7),
  AvatarChoice("octopus", "دماغه شغّالة", "reward", "resumedDays", 1),
  AvatarChoice("duck", "فاصل وهكمل", "reward", "resumedDays", 3),
  AvatarChoice("cat", "رايق بالعافية", "reward", "activeDays", 3),
  AvatarChoice("jelly", "جيلي بيحكي", "reward", "activeDays", 7),
  AvatarChoice("owl", "سهرانوس", "reward", "completed", 15),
  AvatarChoice("turtle", "على مهلو", "reward", "activeDays", 14),
  AvatarChoice("storyteller", "حكّاء الكواكب", "reward", "completed", 30),
  AvatarChoice("dragon", "تنّين الحكاوي", "reward", "activeDays", 30),
  AvatarChoice("chief", "كبير الكائنات", "reward", "activeDays", 60),
];
AvatarChoice avatarById(String id) => avatarChoices.firstWhere(
  (a) => a.id == id,
  orElse: () => avatarChoices.first,
);

class AvatarFace extends StatelessWidget {
  final String id;
  final double size;
  const AvatarFace({super.key, required this.id, this.size = 90});
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: tr(context, 'شخصية ${avatarById(id).name}'),
    child: SizedBox.square(
      dimension: size,
      child: Image.asset(
        'assets/characters/${avatarById(id).id}.png',
        fit: BoxFit.contain,
        cacheWidth: (size * 3).ceil().clamp(192, 1024),
        errorBuilder: (context, error, stack) =>
            const Icon(Icons.face_retouching_natural),
      ),
    ),
  );
}
