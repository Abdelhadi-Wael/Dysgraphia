import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_data.dart';
import '../theme/khatty_theme.dart';
import 'app_language.dart';

/// Lightweight bilingual (English / Arabic) string helper.
///
/// Uses the nearest [Localizations] locale, falling back to English when a
/// widget is pumped standalone in tests without a locale override.
class L10n {
  const L10n(this.language);

  final AppLanguage language;

  bool get isAr => language.isArabic;

  /// Picks [ar] when Arabic is active, otherwise [en].
  String t(String en, String ar) => isAr ? ar : en;

  static L10n of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode;
    return L10n(AppLanguage.fromCode(code));
  }

  // ---- Brand & Navigation ----
  String get appName => t('Khatty', 'خطي');
  String get tagline => t(
    'Playful handwriting adventures with Qalloum',
    'مغامرات ممتعة لتعلم الخط مع قلّوم',
  );
  String get navGames => t('Games', 'الألعاب');
  String get navMyStars => t('My Stars', 'نجومي');
  String get navMyProfile => t('My Profile', 'ملفي');
  String get navResults => t('Results', 'النتائج');
  String get navSettings => t('Settings', 'الإعدادات');
  String get parentPill => t('Parent', 'ولي الأمر');
  String get childModePill => t('Child Mode', 'وضع الطفل');
  String hiName(String name) => t('Hi, $name!', 'أهلاً يا $name!');

  // ---- Common Actions ----
  String get next => t('Next', 'التالي');
  String get back => t('Back', 'رجوع');
  String get skip => t('Skip', 'تخطي');
  String get start => t('Start', 'ابدأ');
  String get cancel => t('Cancel', 'إلغاء');
  String get save => t('Save', 'حفظ');
  String get done => t('Done', 'تم');
  String get delete => t('Delete', 'حذف');
  String get edit => t('Edit', 'تعديل');
  String get playAgain => t('Play again', 'العب مرة أخرى');
  String get backToGames => t('Back to games', 'العودة للألعاب');
  String get settings => t('Settings', 'الإعدادات');
  String get tryAgain => t('Try again', 'حاول مرة أخرى');
  String get check => t('Check', 'تحقّق');
  String get clear => t('Clear', 'مسح');
  String get undo => t('Undo', 'تراجع');
  String get details => t('Details', 'التفاصيل');
  String get close => t('Close', 'إغلاق');
  String get ok => t('OK', 'حسناً');

  // ---- Handedness & Language ----
  String get rightHanded => t('Right-handed', 'أكتب باليمين');
  String get leftHanded => t('Left-handed', 'أكتب باليسار');
  String get languageLabel => t('Language', 'اللغة');
  String get writingHand => t('Writing hand', 'يد الكتابة');

  // ---- Warm-up Shape Names ----
  String warmUpLabel(String id, String fallback) => switch (id) {
    'warmup-down' => t('Lines down', 'خطوط عمودية'),
    'warmup-across' => t('Lines across', 'خطوط أفقية'),
    'warmup-circle' => t('Circles', 'دوائر'),
    'warmup-slants' => t('Slants', 'خطوط مائلة'),
    'warmup-zigzag' => t('Zigzags', 'خطوط متعرجة'),
    'warmup-waves' => t('Waves', 'أمواج'),
    _ => fallback,
  };

  // ---- Months for Short Dates ----
  String formatWhen(DateTime when) {
    final l = when.toLocal();
    final hh = l.hour.toString().padLeft(2, '0');
    final mm = l.minute.toString().padLeft(2, '0');
    const enMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const arMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final m = isAr ? arMonths[l.month - 1] : enMonths[l.month - 1];
    return '${l.day} $m, $hh:$mm';
  }
}

extension L10nContext on BuildContext {
  L10n get l10n => L10n.of(this);
}

/// Compact EN / العربية switcher pill usable on pre-profile screens (Onboarding,
/// Consent, Profile Picker) or anywhere inside a [ProviderScope].
class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(effectiveLanguageProvider);
    final next = current.isArabic ? AppLanguage.en : AppLanguage.ar;
    return Material(
      color: KhattyColors.surfaceCard,
      shape: const StadiumBorder(
        side: BorderSide(color: KhattyColors.surfaceBorder),
      ),
      child: InkWell(
        key: const Key('language-toggle'),
        customBorder: const StadiumBorder(),
        onTap: () {
          ref.read(appLanguageProvider.notifier).set(next);
          final profile = ref.read(appDataProvider).value?.current;
          if (profile != null) {
            ref
                .read(appDataProvider.notifier)
                .updateProfile(profile.copyWith(language: next));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.language_rounded,
                size: 16,
                color: KhattyColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                next.nativeLabel,
                style: const TextStyle(
                  fontFamily: KhattyTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: KhattyColors.childInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
