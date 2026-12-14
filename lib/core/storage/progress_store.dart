import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/history.dart';
import '../models/profile.dart';

/// Saves profiles and their history as JSON files on the device, in the
/// app support folder: `dysgraphia/profiles.json`,
/// `dysgraphia/history_PROFILEID.json` and `dysgraphia/dev.json` (developer
/// options, for the whole device).
///
/// Writes atomically via a `.tmp` file while keeping a `.bak` copy of the
/// previous good file. If a primary file is ever corrupted, it is quarantined
/// as `.corrupt.<timestamp>` and automatically recovered from `.bak` (or an
/// empty fallback) so startup never crashes.
class ProgressStore {
  ProgressStore({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory ?? _defaultBase;

  final Future<Directory> Function() _baseDirectory;

  static const formatVersion = 1;

  static Future<Directory> _defaultBase() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/dysgraphia');

  Future<File> _file(String name) async {
    final dir = await _baseDirectory();
    await dir.create(recursive: true);
    return File('${dir.path}/$name');
  }

  Future<List<Profile>> loadProfiles() async {
    final raw = await _readWithRecovery('profiles.json');
    if (raw == null) return const [];
    final migrated = _migrateProfiles(raw);
    final out = <Profile>[];
    for (final item in (migrated['profiles'] as List? ?? const [])) {
      try {
        out.add(Profile.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (e) {
        debugPrint('ProgressStore: skipping malformed profile entry: $e');
      }
    }
    return out;
  }

  Future<void> saveProfiles(List<Profile> profiles) => _write('profiles.json', {
    'version': formatVersion,
    'profiles': [for (final p in profiles) p.toJson()],
  });

  Future<DevOptions> loadDevOptions() async {
    final raw = await _readWithRecovery('dev.json');
    if (raw == null) return const DevOptions();
    try {
      return DevOptions.fromJson(raw);
    } catch (e) {
      debugPrint('ProgressStore: resetting malformed dev options: $e');
      return const DevOptions();
    }
  }

  Future<void> saveDevOptions(DevOptions o) => _write('dev.json', o.toJson());

  Future<History> loadHistory(String profileId) async {
    final raw = await _readWithRecovery('history_$profileId.json');
    if (raw == null) return History.empty;
    final migrated = _migrateHistory(raw);
    final attempts = <Attempt>[];
    for (final a in (migrated['attempts'] as List? ?? const [])) {
      try {
        attempts.add(Attempt.fromJson(Map<String, dynamic>.from(a as Map)));
      } catch (e) {
        debugPrint('ProgressStore: skipping malformed attempt: $e');
      }
    }
    final checks = <CheckRecord>[];
    for (final c in (migrated['checks'] as List? ?? const [])) {
      try {
        checks.add(CheckRecord.fromJson(Map<String, dynamic>.from(c as Map)));
      } catch (e) {
        debugPrint('ProgressStore: skipping malformed check record: $e');
      }
    }
    final challenges = <ChallengeRecord>[];
    for (final c in (migrated['challenges'] as List? ?? const [])) {
      try {
        challenges.add(
          ChallengeRecord.fromJson(Map<String, dynamic>.from(c as Map)),
        );
      } catch (e) {
        debugPrint('ProgressStore: skipping malformed challenge record: $e');
      }
    }
    final games = <FingerGameRecord>[];
    for (final g in (migrated['games'] as List? ?? const [])) {
      try {
        games.add(
          FingerGameRecord.fromJson(Map<String, dynamic>.from(g as Map)),
        );
      } catch (e) {
        debugPrint('ProgressStore: skipping malformed finger game record: $e');
      }
    }
    return History(
      attempts: attempts,
      checks: checks,
      challenges: challenges,
      games: games,
    );
  }

  Future<void> saveHistory(String profileId, History h) => _write(
    'history_$profileId.json',
    {'version': formatVersion, ...h.toJson()},
  );

  Future<void> deleteHistory(String profileId) async {
    final f = await _file('history_$profileId.json');
    if (await f.exists()) await f.delete();
    final bak = File('${f.path}.bak');
    if (await bak.exists()) await bak.delete();
  }

  /// Migrates older `profiles.json` payloads (including unversioned v0 files)
  /// to [formatVersion].
  Map<String, dynamic> _migrateProfiles(Map<String, dynamic> json) {
    final version = (json['version'] as num?)?.toInt() ?? 0;
    if (version >= formatVersion) return json;
    return {
      'version': formatVersion,
      'profiles': json['profiles'] as List? ?? const [],
    };
  }

  /// Migrates older `history_*.json` payloads (including unversioned v0 files)
  /// to [formatVersion].
  Map<String, dynamic> _migrateHistory(Map<String, dynamic> json) {
    final version = (json['version'] as num?)?.toInt() ?? 0;
    if (version >= formatVersion) return json;
    return {
      'version': formatVersion,
      'attempts': json['attempts'] as List? ?? const [],
      'checks': json['checks'] as List? ?? const [],
      'challenges': json['challenges'] as List? ?? const [],
      'games': json['games'] as List? ?? const [],
    };
  }

  Future<Map<String, dynamic>?> _decodeFile(File file) async {
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Root JSON value must be an object');
    }
    return decoded;
  }

  Future<Map<String, dynamic>?> _readWithRecovery(String name) async {
    final f = await _file(name);
    final bak = File('${f.path}.bak');

    if (await f.exists()) {
      try {
        return await _decodeFile(f);
      } catch (e) {
        debugPrint('ProgressStore: primary file "$name" is corrupted: $e');
        await _quarantine(f);
      }
    }

    if (await bak.exists()) {
      try {
        final recovered = await _decodeFile(bak);
        if (recovered != null) {
          await bak.copy(f.path);
          return recovered;
        }
      } catch (e) {
        debugPrint('ProgressStore: backup file "$name.bak" is corrupted: $e');
        await _quarantine(bak);
      }
    }

    return null;
  }

  Future<void> _quarantine(File file) async {
    try {
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      await file.rename('${file.path}.corrupt.$stamp');
    } catch (_) {
      // Best effort: never fail startup if quarantine rename fails.
    }
  }

  /// Writes to a temporary file first, backs up the previous good file to
  /// `.bak`, then renames `.tmp` over the target so a crash mid-write never
  /// leaves a half-written file.
  Future<void> _write(String name, Map<String, dynamic> json) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    final bak = File('${f.path}.bak');
    await tmp.writeAsString(jsonEncode(json), flush: true);
    if (await f.exists()) {
      await f.copy(bak.path);
    }
    await tmp.rename(f.path);
  }
}

/// Developer options: shortcuts for testing and demos, for every profile on
/// the device.
class DevOptions {
  const DevOptions({this.unlockAll = false});

  /// Every journey challenge can be opened, finished or not.
  final bool unlockAll;

  Map<String, dynamic> toJson() => {'unlockAll': unlockAll};

  factory DevOptions.fromJson(Map<String, dynamic> j) =>
      DevOptions(unlockAll: j['unlockAll'] as bool? ?? false);
}
