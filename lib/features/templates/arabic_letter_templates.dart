import '../../core/models/stroke.dart';
import 'letter_templates.dart';
import 'template_builder.dart';

/// Spoken/display Arabic names for each of the 28 standard Arabic letters.
const arabicLetterNames = <String, String>{
  'ا': 'ألف',
  'ب': 'باء',
  'ت': 'تاء',
  'ث': 'ثاء',
  'ج': 'جيم',
  'ح': 'حاء',
  'خ': 'خاء',
  'د': 'دال',
  'ذ': 'ذال',
  'ر': 'راء',
  'ز': 'زاي',
  'س': 'سين',
  'ش': 'شين',
  'ص': 'صاد',
  'ض': 'ضاد',
  'ط': 'طاء',
  'ظ': 'ظاء',
  'ع': 'عين',
  'غ': 'غين',
  'ف': 'فاء',
  'ق': 'قاف',
  'ك': 'كاف',
  'ل': 'لام',
  'م': 'ميم',
  'ن': 'نون',
  'ه': 'هاء',
  'و': 'واو',
  'ي': 'ياء',
};

/// Isolated forms of all 28 standard Arabic letters, drawn right-to-left with
/// dots and vertical bars last, in the same line-unit coordinate system as
/// [latinLowercase] (baseline y = 0, midline -0.5, top -1, descender +0.5).
final Map<String, LetterTemplate> arabicLetters = {
  for (final t in _arabicLetters()) t.letter: t,
};

bool isArabicLetter(String id) => arabicLetters.containsKey(id);

/// Boat shape shared by ب ت ث (drawn right-to-left on the baseline).
Stroke _boat() => stroke([
  line(0.90, -0.28, 0.90, -0.10),
  arc(0.80, -0.10, 0.10, 0, -90),
  line(0.80, 0.0, 0.10, 0.0),
  arc(0.10, -0.10, 0.10, 270, -90),
  line(0.0, -0.10, 0.0, -0.28),
]);

/// Body shared by ج ح خ: top wave left-to-right, then wide belly sweeping down.
Stroke _haaBody() => stroke([
  line(0.08, -0.46, 0.28, -0.54),
  line(0.28, -0.54, 0.64, -0.48),
  line(0.64, -0.48, 0.30, -0.29),
  arc(0.40, 0.05, 0.36, 105, 195),
]);

/// Angled curve shared by د ذ, resting on the baseline.
Stroke _dalBody() => stroke([
  line(0.18, -0.48, 0.48, -0.14),
  arc(0.34, -0.14, 0.14, 0, -90),
  line(0.34, 0.0, 0.0, 0.0),
]);

/// Sweeping crescent shared by ر ز.
Stroke _raaBody() => stroke([arc(0.10, -0.25, 0.36, 0, -105, ry: 0.58)]);

/// Teeth + deep bowl shared by س ش (drawn right-to-left).
Stroke _seenBody() => stroke([
  arc(0.98, -0.22, 0.12, 0, -180),
  arc(0.74, -0.22, 0.12, 0, -180),
  line(0.62, -0.22, 0.62, 0.04),
  arc(0.32, 0.04, 0.30, 0, -185, ry: 0.32),
  line(0.02, 0.01, 0.02, -0.18),
]);

/// Teardrop loop + bowl shared by ص ض.
Stroke _sadBody() => stroke([
  arc(0.86, -0.12, 0.24, 155, -180, ry: 0.18),
  line(1.08, 0.0, 0.58, 0.0),
  line(0.58, 0.0, 0.58, -0.14),
  line(0.58, -0.14, 0.58, 0.04),
  arc(0.29, 0.04, 0.29, 0, -185, ry: 0.30),
  line(0.0, 0.01, 0.0, -0.18),
]);

/// Teardrop loop on the baseline shared by ط ظ.
Stroke _taaLoop() => stroke([
  arc(0.42, -0.14, 0.28, 155, -180, ry: 0.18),
  line(0.68, 0.0, 0.0, 0.0),
]);

/// Upper hook + lower belly shared by ع غ.
Stroke _ainBody() =>
    stroke([arc(0.34, -0.38, 0.16, 40, 220), arc(0.38, 0.10, 0.34, 105, 195)]);

LetterTemplate _ar(String letter, List<Stroke> strokes) => LetterTemplate(
  letter,
  strokes,
  label: 'حرف ${arabicLetterNames[letter] ?? letter}',
);

List<LetterTemplate> _arabicLetters() => [
  _ar('ا', [
    stroke([line(0.0, -0.95, 0.0, 0.0)]),
  ]),
  _ar('ب', [
    _boat(),
    stroke([dot(0.45, 0.22)]),
  ]),
  _ar('ت', [
    _boat(),
    stroke([dot(0.35, -0.44)]),
    stroke([dot(0.55, -0.44)]),
  ]),
  _ar('ث', [
    _boat(),
    stroke([dot(0.34, -0.40)]),
    stroke([dot(0.56, -0.40)]),
    stroke([dot(0.45, -0.56)]),
  ]),
  _ar('ج', [
    _haaBody(),
    stroke([dot(0.40, 0.06)]),
  ]),
  _ar('ح', [_haaBody()]),
  _ar('خ', [
    _haaBody(),
    stroke([dot(0.38, -0.72)]),
  ]),
  _ar('د', [_dalBody()]),
  _ar('ذ', [
    _dalBody(),
    stroke([dot(0.30, -0.66)]),
  ]),
  _ar('ر', [_raaBody()]),
  _ar('ز', [
    _raaBody(),
    stroke([dot(0.34, -0.48)]),
  ]),
  _ar('س', [_seenBody()]),
  _ar('ش', [
    _seenBody(),
    stroke([dot(0.76, -0.48)]),
    stroke([dot(0.96, -0.48)]),
    stroke([dot(0.86, -0.64)]),
  ]),
  _ar('ص', [_sadBody()]),
  _ar('ض', [
    _sadBody(),
    stroke([dot(0.86, -0.48)]),
  ]),
  _ar('ط', [
    _taaLoop(),
    stroke([line(0.22, -0.95, 0.22, -0.04)]),
  ]),
  _ar('ظ', [
    _taaLoop(),
    stroke([line(0.22, -0.95, 0.22, -0.04)]),
    stroke([dot(0.46, -0.52)]),
  ]),
  _ar('ع', [_ainBody()]),
  _ar('غ', [
    _ainBody(),
    stroke([dot(0.34, -0.72)]),
  ]),
  _ar('ف', [
    stroke([
      arc(0.78, -0.36, 0.13, 0, 360),
      line(0.91, -0.36, 0.91, -0.10),
      arc(0.81, -0.10, 0.10, 0, -90),
      line(0.81, 0.0, 0.10, 0.0),
      arc(0.10, -0.10, 0.10, 270, -90),
      line(0.0, -0.10, 0.0, -0.25),
    ]),
    stroke([dot(0.78, -0.66)]),
  ]),
  _ar('ق', [
    stroke([
      arc(0.55, -0.36, 0.13, 0, 360),
      line(0.68, -0.36, 0.68, 0.04),
      arc(0.34, 0.04, 0.34, 0, -185, ry: 0.32),
      line(0.0, 0.01, 0.0, -0.18),
    ]),
    stroke([dot(0.45, -0.66)]),
    stroke([dot(0.65, -0.66)]),
  ]),
  _ar('ك', [
    stroke([
      line(0.74, -0.95, 0.74, -0.10),
      arc(0.64, -0.10, 0.10, 0, -90),
      line(0.64, 0.0, 0.10, 0.0),
      arc(0.10, -0.10, 0.10, 270, -90),
      line(0.0, -0.10, 0.0, -0.24),
    ]),
    stroke([
      arc(0.38, -0.58, 0.09, 30, 200),
      line(0.32, -0.50, 0.45, -0.40),
      line(0.45, -0.40, 0.28, -0.34),
    ]),
  ]),
  _ar('ل', [
    stroke([
      line(0.58, -0.95, 0.58, 0.02),
      arc(0.29, 0.02, 0.29, 0, -185, ry: 0.30),
      line(0.0, -0.01, 0.0, -0.22),
    ]),
  ]),
  _ar('م', [
    stroke([
      arc(0.42, -0.26, 0.14, 180, -340),
      line(0.28, -0.22, 0.06, -0.22),
      line(0.06, -0.22, 0.06, 0.38),
    ]),
  ]),
  _ar('ن', [
    stroke([
      line(0.62, -0.24, 0.62, 0.04),
      arc(0.31, 0.04, 0.31, 0, -185, ry: 0.32),
      line(0.0, 0.01, 0.0, -0.22),
    ]),
    stroke([dot(0.31, -0.32)]),
  ]),
  _ar('ه', [
    stroke([arc(0.26, -0.26, 0.26, 90, -360)]),
  ]),
  _ar('و', [
    stroke([
      arc(0.43, -0.34, 0.15, 0, 360),
      arc(0.14, -0.34, 0.44, 0, -105, ry: 0.66),
    ]),
  ]),
  _ar('ي', [
    stroke([
      arc(0.50, -0.36, 0.14, 30, 210),
      line(0.43, -0.24, 0.58, -0.11),
      arc(0.31, 0.04, 0.31, 30, -215, ry: 0.30),
      line(0.0, 0.01, 0.0, -0.18),
    ]),
    stroke([dot(0.22, 0.46)]),
    stroke([dot(0.40, 0.46)]),
  ]),
];
