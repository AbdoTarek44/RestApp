import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'english_ui.dart';

class AppLanguage extends ChangeNotifier {
  AppLanguage._();
  static final instance = AppLanguage._();
  String _code = 'ar';
  String get code => _code;
  Locale get locale => Locale(_code);
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _code = prefs.getString('ui_language_v16') == 'en' ? 'en' : 'ar';
  }

  Future<void> choose(String code) async {
    if (!['ar', 'en'].contains(code)) throw ArgumentError.value(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ui_language_v16', code);
    await prefs.setBool('ui_language_chosen_v16', true);
    _code = code;
    notifyListeners();
  }

  static AppLanguage of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.notifier ??
      instance;
}

class LanguageScope extends InheritedNotifier<AppLanguage> {
  LanguageScope({super.key, required super.child})
    : super(notifier: AppLanguage.instance);
}

TextDirection uiDirection(BuildContext context) =>
    AppLanguage.of(context).code == 'ar'
    ? TextDirection.rtl
    : TextDirection.ltr;
TextDirection contentDirection(String value) {
  final first = RegExp(r'[A-Za-z\u0621-\u064a\u066e-\u06d3]')
      .firstMatch(value)
      ?.group(0);
  return first != null && RegExp(r'[A-Za-z]').hasMatch(first)
      ? TextDirection.ltr
      : TextDirection.rtl;
}

String tr(BuildContext context, String value) =>
    AppLanguage.of(context).code == 'ar' ? value : englishUi(value);

// Only application-owned UI uses this widget. Conversation text, user names,
// memories, summaries and administrator announcements remain ordinary Text.
class UiText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;
  final String? semanticsLabel;
  const UiText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.overflow,
    this.maxLines,
    this.softWrap,
    this.semanticsLabel,
  });
  @override
  Widget build(BuildContext context) => Text(
    tr(context, data),
    style: style,
    textAlign: textAlign,
    textDirection: textDirection,
    overflow: overflow,
    maxLines: maxLines,
    softWrap: softWrap,
    semanticsLabel: semanticsLabel == null
        ? null
        : tr(context, semanticsLabel!),
  );
}

class LanguagePicker extends StatelessWidget {
  final VoidCallback? onDone;
  const LanguagePicker({super.key, this.onDone});
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.language_rounded, size: 42, color: Color(0xFF153047)),
      const SizedBox(height: 16),
      const Text(
        'اختار لغة التطبيق',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        textDirection: TextDirection.rtl,
      ),
      const SizedBox(height: 6),
      const Text(
        'Choose your app language',
        style: TextStyle(fontSize: 18),
        textDirection: TextDirection.ltr,
      ),
      const SizedBox(height: 24),
      for (final entry in const {'ar': 'العربية', 'en': 'English'}.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: OutlinedButton(
            key: Key('language-${entry.key}'),
            onPressed: () async {
              await AppLanguage.instance.choose(entry.key);
              onDone?.call();
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(entry.value, style: const TextStyle(fontSize: 19)),
                  if (AppLanguage.of(context).code == entry.key) ...[
                    const SizedBox(width: 14),
                    const Icon(Icons.check_circle_outline),
                  ],
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 14),
    ],
  );
}

class LanguageScreen extends StatelessWidget {
  final VoidCallback onDone;
  const LanguageScreen({super.key, required this.onDone});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: LanguagePicker(onDone: onDone),
        ),
      ),
    ),
  );
}

Future<void> showLanguagePicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LanguagePicker(onDone: () => Navigator.pop(sheet)),
        ),
      ),
    );
