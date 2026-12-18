import 'dart:math' as math;

import '../i18n/app_language.dart';
import '../utils/time.dart';

enum Hand { left, right }

/// A learner practising on this device.
class Profile {
  Profile({
    required this.id,
    required this.name,
    this.avatar = 0,
    this.hand = Hand.right,
    this.language = AppLanguage.en,
    this.researchCode,
    this.readAloud = false,
    this.sounds = true,
    DateTime? createdAt,
  }) : createdAt = utcMillis(createdAt ?? DateTime.now());

  /// Creates a profile with a fresh random id.
  factory Profile.create({
    required String name,
    int avatar = 0,
    Hand hand = Hand.right,
    AppLanguage language = AppLanguage.en,
    String? researchCode,
    bool readAloud = false,
    bool sounds = true,
  }) => Profile(
    id: newId(),
    name: name,
    avatar: avatar,
    hand: hand,
    language: language,
    researchCode: researchCode,
    readAloud: readAloud,
    sounds: sounds,
  );

  final String id;

  /// First name or nickname, shown only on this device.
  final String name;

  /// Index into the avatar pictures (see profile_avatar.dart).
  final int avatar;
  final Hand hand;

  /// Interface and handwriting curriculum language for this learner.
  final AppLanguage language;

  /// Optional code like "P01" used in exported files instead of the name,
  /// so research data never contains real names.
  final String? researchCode;

  /// Read instructions and tips aloud.
  final bool readAloud;

  /// Play sound effects (stars, finishing, a gentle "try again").
  final bool sounds;
  final DateTime createdAt;

  Profile copyWith({
    String? name,
    int? avatar,
    Hand? hand,
    AppLanguage? language,
    String? Function()? researchCode,
    bool? readAloud,
    bool? sounds,
  }) => Profile(
    id: id,
    name: name ?? this.name,
    avatar: avatar ?? this.avatar,
    hand: hand ?? this.hand,
    language: language ?? this.language,
    researchCode: researchCode != null ? researchCode() : this.researchCode,
    readAloud: readAloud ?? this.readAloud,
    sounds: sounds ?? this.sounds,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatar': avatar,
    'hand': hand.name,
    'language': language.name,
    'researchCode': researchCode,
    'readAloud': readAloud,
    'sounds': sounds,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    name: j['name'] as String,
    avatar: (j['avatar'] as num?)?.toInt() ?? 0,
    hand: Hand.values.byName(j['hand'] as String? ?? 'right'),
    language: AppLanguage.fromCode(j['language'] as String?),
    researchCode: j['researchCode'] as String?,
    // Older files have no audio settings: read-aloud off, sounds on.
    readAloud: j['readAloud'] as bool? ?? false,
    sounds: j['sounds'] as bool? ?? true,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

final _rnd = math.Random();

/// Short unique id: time plus randomness, e.g. "m3x9k2a7f1".
String newId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    _rnd.nextInt(1 << 30).toRadixString(36);
