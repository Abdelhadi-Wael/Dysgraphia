import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../canvas/writing_canvas.dart';
import '../canvas/writing_controller.dart';
import 'profile_avatar.dart';

/// Create or edit a profile. Matches Figma `S-03_ChildProfile_Setup`.
class ProfileFormPage extends ConsumerStatefulWidget {
  const ProfileFormPage({
    super.key,
    this.profile,
    this.firstRun = false,
    this.initialDraft,
    this.onDraftReady,
    this.onBack,
  });

  /// The profile to edit; null creates a new one.
  final Profile? profile;
  final bool firstRun;

  /// Pre-fills fields when returning from [HandOverPage] during onboarding.
  final Profile? initialDraft;

  /// When set, tapping the submit button returns the new [Profile] instead of
  /// saving immediately (used by onboarding before [HandOverPage]).
  final ValueChanged<Profile>? onDraftReady;
  final VoidCallback? onBack;

  @override
  ConsumerState<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends ConsumerState<ProfileFormPage> {
  Profile? get _seed => widget.profile ?? widget.initialDraft;
  late final _name = TextEditingController(text: _seed?.name);
  late final _code = TextEditingController(text: _seed?.researchCode);
  late var _avatar = _seed?.avatar ?? 0;
  late var _hand = _seed?.hand ?? Hand.right;
  late AppLanguage _language =
      _seed?.language ?? ref.read(effectiveLanguageProvider);
  late var _readAloud = _seed?.readAloud ?? false;
  late var _sounds = _seed?.sounds ?? true;
  final _penTest = WritingController();
  String? _nameError;
  var _saving = false;

  bool get _editing => widget.profile != null;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _penTest.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = l.t('Enter a name', 'اكتب اسماً'));
      return;
    }
    final code = _code.text.trim();
    if (widget.onDraftReady != null && !_editing) {
      widget.onDraftReady!(
        Profile.create(
          name: name,
          avatar: _avatar,
          hand: _hand,
          language: _language,
          researchCode: code.isEmpty ? null : code,
          readAloud: _readAloud,
          sounds: _sounds,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final data = ref.read(appDataProvider.notifier);
    final navigator = Navigator.of(context);
    if (_editing) {
      await data.updateProfile(
        widget.profile!.copyWith(
          name: name,
          avatar: _avatar,
          hand: _hand,
          language: _language,
          researchCode: () => code.isEmpty ? null : code,
          readAloud: _readAloud,
          sounds: _sounds,
        ),
      );
    } else {
      await data.addProfile(
        Profile.create(
          name: name,
          avatar: _avatar,
          hand: _hand,
          language: _language,
          researchCode: code.isEmpty ? null : code,
          readAloud: _readAloud,
          sounds: _sounds,
        ),
      );
    }
    // On first run this page is the start screen itself and the app moves
    // on by itself; otherwise go back to where we came from.
    if (!widget.firstRun && navigator.canPop()) navigator.pop();
  }

  Future<void> _delete() async {
    final p = widget.profile!;
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.t('Delete ${p.name}?', 'حذف ${p.name}؟')),
        content: Text(
          l.t(
            'This removes the profile and all of its practice history from '
                'this device. Exported files are kept. This cannot be undone.',
            'سيؤدي هذا إلى حذف الملف وسجل التمرين بالكامل من هذا الجهاز. تبقى الملفات المصدّرة محفوظة ولا يمكن التراجع.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(appDataProvider.notifier).deleteProfile(p.id);
    navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      appBar: widget.firstRun
          ? null
          : AppBar(
              title: Text(
                _editing
                    ? l.t('Edit profile', 'تعديل الملف')
                    : l.t('Add someone', 'إضافة متعلم'),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.firstRun) ...[
                    if (widget.onBack != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('profile-back'),
                          onPressed: widget.onBack,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: Text(l.back),
                        ),
                      ),
                    const Center(
                      child: QalloumMascot(pose: QalloumPose.wave, height: 92),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.t('Set up your learner', 'إعداد ملف الطفل'),
                      style: text.headlineMedium?.copyWith(
                        color: KhattyColors.childInk,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.t(
                        'Tell us who is going to practise with Qalloum.',
                        'أخبرنا من سيتدرّب اليوم مع قلّوم.',
                      ),
                      style: text.bodyLarge?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                  ],
                  KhattyPastelCard(
                    background: KhattyColors.surfaceCard,
                    borderColor: KhattyColors.surfaceBorder,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: const Key('profile-name'),
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.t(
                              'Name or nickname',
                              'الاسم أو اللقب',
                            ),
                            errorText: _nameError,
                          ),
                          onChanged: (_) {
                            if (_nameError != null) {
                              setState(() => _nameError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        Text(l.t('Picture', 'الصورة'), style: text.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < profileAvatars.length; i++)
                              InkWell(
                                key: Key('avatar-$i'),
                                customBorder: const CircleBorder(),
                                onTap: () => setState(() => _avatar = i),
                                child: ProfileAvatar(
                                  avatar: i,
                                  size: 46,
                                  selected: i == _avatar,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l.t('Language & letters', 'اللغة والحروف'),
                          style: text.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<AppLanguage>(
                          key: const Key('profile-language'),
                          showSelectedIcon: false,
                          segments: [
                            for (final lang in AppLanguage.values)
                              ButtonSegment(
                                value: lang,
                                label: Text(lang.nativeLabel),
                              ),
                          ],
                          selected: {_language},
                          onSelectionChanged: (s) {
                            final next = s.single;
                            setState(() => _language = next);
                            if (widget.firstRun) {
                              ref.read(appLanguageProvider.notifier).set(next);
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        Text(l.writingHand, style: text.titleSmall),
                        const SizedBox(height: 8),
                        SegmentedButton<Hand>(
                          segments: [
                            ButtonSegment(
                              value: Hand.left,
                              label: Text(l.t('Left', 'اليسار')),
                            ),
                            ButtonSegment(
                              value: Hand.right,
                              label: Text(l.t('Right', 'اليمين')),
                            ),
                          ],
                          selected: {_hand},
                          onSelectionChanged: (s) =>
                              setState(() => _hand = s.single),
                        ),
                        const SizedBox(height: 12),
                        if (widget.firstRun) ...[
                          Text(
                            l.t(
                              'Try your pen or finger',
                              'جرّب القلم أو إصبعك',
                            ),
                            style: text.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          ListenableBuilder(
                            listenable: _penTest,
                            builder: (context, _) {
                              final detected = !_penTest.isEmpty;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    height: 104,
                                    decoration: BoxDecoration(
                                      color: KhattyColors.canvasPaper,
                                      borderRadius: BorderRadius.circular(
                                        KhattyRadii.card,
                                      ),
                                      border: Border.all(
                                        color: detected
                                            ? KhattyColors.success
                                            : KhattyColors.surfaceBorder,
                                        width: detected ? 1.8 : 1.2,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: WritingCanvas(
                                      key: const Key('profile-pen-test'),
                                      controller: _penTest,
                                      showGuides: false,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: KhattyPillBadge(
                                          label: detected
                                              ? l.t(
                                                  'Input detected',
                                                  'تم استشعار الكتابة',
                                                )
                                              : l.t(
                                                  'Scribble above to test',
                                                  'ارسم بالأعلى للتجربة',
                                                ),
                                          icon: detected
                                              ? Icons
                                                    .check_circle_outline_rounded
                                              : Icons.gesture_rounded,
                                          background: detected
                                              ? KhattyColors.successSoft
                                              : KhattyColors.primarySoft,
                                          foreground: detected
                                              ? KhattyColors.success
                                              : KhattyColors.primaryDark,
                                        ),
                                      ),
                                      if (detected)
                                        TextButton(
                                          onPressed: _penTest.clear,
                                          child: Text(l.clear),
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                        SwitchListTile(
                          key: const Key('profile-read-aloud'),
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(
                            Icons.record_voice_over_outlined,
                          ),
                          title: Text(
                            l.t(
                              'Read instructions aloud',
                              'قراءة التعليمات بصوت عالٍ',
                            ),
                          ),
                          value: _readAloud,
                          onChanged: (v) => setState(() => _readAloud = v),
                        ),
                        SwitchListTile(
                          key: const Key('profile-sounds'),
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.music_note_outlined),
                          title: Text(l.t('Sounds', 'الأصوات')),
                          value: _sounds,
                          onChanged: (v) => setState(() => _sounds = v),
                        ),
                        const SizedBox(height: 4),
                        // Most people never need this, so it starts folded away
                        // (open when editing a profile that already has a code).
                        ExpansionTile(
                          key: const Key('research-section'),
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            l.t('For research (optional)', 'للبحث (اختياري)'),
                          ),
                          initiallyExpanded: _code.text.isNotEmpty,
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          children: [
                            TextField(
                              key: const Key('profile-code'),
                              controller: _code,
                              decoration: InputDecoration(
                                labelText: l.t('Research code', 'رمز البحث'),
                                helperText: l.t(
                                  'A code like P01, used instead of the name in '
                                      'exported files',
                                  'رمز مثل P01 يُستخدم بدلاً من الاسم في الملفات المصدّرة',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                          ),
                          child: Text(
                            _editing
                                ? l.t('Save changes', 'حفظ التغييرات')
                                : (widget.onDraftReady != null
                                      ? l.t('Save & continue', 'حفظ ومتابعة')
                                      : (widget.firstRun
                                            ? l.t("Let's start", 'هيا نبدأ')
                                            : l.t('Add', 'إضافة'))),
                          ),
                        ),
                        if (_editing) ...[
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _delete,
                            style: TextButton.styleFrom(
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .error,
                            ),
                            child: Text(l.t('Delete profile', 'حذف الملف')),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
