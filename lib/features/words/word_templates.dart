import '../../core/i18n/app_language.dart';
import '../../core/models/stroke.dart';
import '../templates/arabic_letter_templates.dart';
import '../templates/letter_templates.dart';

/// Gap between letters in a model word, in line units (the x-height is
/// 0.5, so a little under a third of a small letter).
const letterGap = 0.15;

/// One letter placed inside a word.
class PlacedLetter {
  const PlacedLetter(this.template, this.dx);

  final LetterTemplate template;

  /// How far the letter is moved right from its own x = 0.
  final double dx;

  Drawing get drawing => template.drawing.shifted(dx, 0);
}

/// A short word built from the letter templates with even gaps, so it shows
/// the same stroke order as single letters.
///
/// When [rtl] is true (Arabic words), the first letter of [word] sits on the
/// right and subsequent letters step leftward, matching Arabic writing order.
class WordTemplate {
  WordTemplate(this.word, {this.rtl = false})
    : assert(
        word
            .split('')
            .every((rtl ? arabicLetters : latinLowercase).containsKey),
      ),
      letters = _place(word, rtl: rtl);

  final String word;
  final bool rtl;
  final List<PlacedLetter> letters;

  /// Id saved in history (Attempt.letter), kept apart from letter ids.
  String get id => 'word-$word';

  /// The whole word as one template, to show as a model.
  late final LetterTemplate model = LetterTemplate(id, [
    for (final l in letters) ...l.drawing.strokes,
  ], label: rtl ? 'كلمة: $word' : 'Word: $word');

  Drawing get drawing => model.drawing;

  /// Right edge in line units.
  double get width => model.width;

  static List<PlacedLetter> _place(String word, {required bool rtl}) {
    final table = rtl ? arabicLetters : latinLowercase;
    final chars = word.split('');
    if (!rtl) {
      final out = <PlacedLetter>[];
      var cursor = 0.0;
      for (final c in chars) {
        final t = table[c]!;
        final (minX, _, maxX, _) = t.drawing.bounds!;
        out.add(PlacedLetter(t, cursor - minX));
        cursor += maxX - minX + letterGap;
      }
      return out;
    }
    // Arabic RTL: lay characters out visually left-to-right in reverse reading
    // order so the first character sits on the far right, while keeping
    // [letters] in reading/writing order (first character first).
    final visual = <PlacedLetter>[];
    var cursor = 0.0;
    for (final c in chars.reversed) {
      final t = table[c]!;
      final (minX, _, maxX, _) = t.drawing.bounds!;
      visual.add(PlacedLetter(t, cursor - minX));
      cursor += maxX - minX + letterGap;
    }
    return visual.reversed.toList(growable: false);
  }
}

/// A group of practice words that only use letters taught by then.
class WordGroup {
  const WordGroup(this.name, this.words);

  final String name;
  final List<String> words;
}

/// Short, familiar English words, grouped by the journey level whose letters
/// they need (round letters; lines and arches; slants and more).
const wordGroups = [
  WordGroup('Round letters', ['go', 'dog', 'cod', 'add']),
  WordGroup('Lines and arches', ['cat', 'hat', 'pin', 'map', 'bird', 'lamp']),
  WordGroup('Slants and more', ['sun', 'yes', 'box', 'fox', 'web', 'jump']),
];

/// Short, familiar Arabic words for stroke-by-stroke practice, starting with
/// naturally non-joining words before introducing short everyday words.
const arabicWordGroups = [
  WordGroup('كلمات بحروف منفصلة', ['دار', 'ورد', 'دور', 'رز', 'دود']),
  WordGroup('كلمات قصيرة', ['نار', 'نور', 'باب', 'توت', 'موز', 'ولد']),
  WordGroup('كلمات يومية', ['قمر', 'شمس', 'سمك', 'قلم', 'جمل']),
];

List<WordGroup> wordGroupsFor(AppLanguage language) =>
    language.isArabic ? arabicWordGroups : wordGroups;

final Map<String, WordTemplate> practiceWords = {
  for (final g in wordGroups)
    for (final w in g.words) 'word-$w': WordTemplate(w),
};

final Map<String, WordTemplate> arabicPracticeWords = {
  for (final g in arabicWordGroups)
    for (final w in g.words) 'word-$w': WordTemplate(w, rtl: true),
};

Map<String, WordTemplate> practiceWordsFor(AppLanguage language) =>
    language.isArabic ? arabicPracticeWords : practiceWords;

WordTemplate wordTemplateFor(String id) =>
    practiceWords[id] ?? arabicPracticeWords[id]!;

bool isWordId(String id) => id.startsWith('word-');
