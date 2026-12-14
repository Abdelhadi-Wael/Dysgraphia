import 'dart:ui' show Locale;

/// Language and writing-track choice for a learner profile or the onboarding
/// flow. English and Arabic keep separate alphabets, journeys, and word tracks.
enum AppLanguage {
  en('English', 'EN', 'en-US'),
  ar('العربية', 'عربي', 'ar-SA');

  const AppLanguage(this.nativeLabel, this.shortLabel, this.ttsLocale);

  /// Name of the language in its own script.
  final String nativeLabel;

  /// Compact toggle label for headers and chips.
  final String shortLabel;

  /// BCP-47 locale passed to `flutter_tts`.
  final String ttsLocale;

  Locale get locale => Locale(name);
  bool get isArabic => this == AppLanguage.ar;
  bool get isRtl => isArabic;

  static AppLanguage fromCode(String? code) =>
      code == 'ar' ? AppLanguage.ar : AppLanguage.en;
}
