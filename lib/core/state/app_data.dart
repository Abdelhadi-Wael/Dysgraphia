import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/app_language.dart';
import '../models/history.dart';
import '../models/profile.dart';
import '../storage/progress_store.dart';

/// Where data is saved. Tests override this with a temporary folder.
final progressStoreProvider = Provider<ProgressStore>((ref) => ProgressStore());

/// The profiles on this device, who is practising now, and their history.
class AppData {
  const AppData({
    required this.profiles,
    this.current,
    required this.history,
    this.dev = const DevOptions(),
  });

  final List<Profile> profiles;

  /// Null while nobody is chosen (the profile picker is shown).
  final Profile? current;

  /// History of [current]; empty when nobody is chosen.
  final History history;

  final DevOptions dev;

  AppData copyWith({
    List<Profile>? profiles,
    Profile? Function()? current,
    History? history,
    DevOptions? dev,
  }) => AppData(
    profiles: profiles ?? this.profiles,
    current: current == null ? this.current : current(),
    history: history ?? this.history,
    dev: dev ?? this.dev,
  );
}

/// Loads and changes [AppData]. Every change is saved before the state
/// updates, so what the screen shows is what is on disk.
class AppDataNotifier extends AsyncNotifier<AppData> {
  ProgressStore get _store => ref.read(progressStoreProvider);
  AppData? get _data => state.value;

  @override
  Future<AppData> build() async {
    final profiles = await _store.loadProfiles();
    // One profile: go straight in. Several: let them pick.
    final current = profiles.length == 1 ? profiles.single : null;
    return AppData(
      profiles: profiles,
      current: current,
      history: current == null
          ? History.empty
          : await _store.loadHistory(current.id),
      dev: await _store.loadDevOptions(),
    );
  }

  /// Switches to the profile with [id], or back to the picker with null.
  Future<void> select(String? id) async {
    final data = _data;
    if (data == null) return;
    Profile? profile;
    if (id != null) {
      for (final p in data.profiles) {
        if (p.id == id) {
          profile = p;
          break;
        }
      }
    }
    final history = profile == null
        ? History.empty
        : await _store.loadHistory(profile.id);
    state = AsyncData(data.copyWith(current: () => profile, history: history));
  }

  /// Adds a profile and switches to it.
  Future<void> addProfile(Profile p) async {
    final data = _data;
    if (data == null) return;
    final profiles = [...data.profiles, p];
    await _store.saveProfiles(profiles);
    state = AsyncData(
      data.copyWith(
        profiles: profiles,
        current: () => p,
        history: History.empty,
      ),
    );
  }

  Future<void> updateProfile(Profile p) async {
    final data = _data;
    if (data == null) return;
    final profiles = [
      for (final old in data.profiles) old.id == p.id ? p : old,
    ];
    await _store.saveProfiles(profiles);
    state = AsyncData(
      data.copyWith(
        profiles: profiles,
        current: () => data.current?.id == p.id ? p : data.current,
      ),
    );
  }

  /// Deletes a profile and everything it did on this device.
  Future<void> deleteProfile(String id) async {
    final data = _data;
    if (data == null) return;
    final profiles = [...data.profiles.where((p) => p.id != id)];
    await _store.saveProfiles(profiles);
    await _store.deleteHistory(id);
    final wasCurrent = data.current?.id == id;
    state = AsyncData(
      data.copyWith(
        profiles: profiles,
        current: () => wasCurrent ? null : data.current,
        history: wasCurrent ? History.empty : data.history,
      ),
    );
  }

  Future<void> setDevOptions(DevOptions o) async {
    final data = _data;
    if (data == null) return;
    await _store.saveDevOptions(o);
    state = AsyncData(data.copyWith(dev: o));
  }

  Future<void> addAttempt(Attempt a) {
    final data = _data;
    if (data == null) return Future.value();
    return _saveHistory(data.history.withAttempt(a));
  }

  Future<void> addCheck(CheckRecord c) {
    final data = _data;
    if (data == null) return Future.value();
    return _saveHistory(data.history.withCheck(c));
  }

  Future<void> addChallenge(ChallengeRecord c) {
    final data = _data;
    if (data == null) return Future.value();
    return _saveHistory(data.history.withChallenge(c));
  }

  Future<void> addFingerGame(FingerGameRecord g) {
    final data = _data;
    if (data == null) return Future.value();
    return _saveHistory(data.history.withGame(g));
  }

  /// Clears all practice attempts, challenges, and checks for the current
  /// profile while keeping the profile itself.
  Future<void> clearCurrentHistory() async {
    final data = _data;
    final current = data?.current;
    if (data == null || current == null) return;
    await _store.deleteHistory(current.id);
    state = AsyncData(data.copyWith(history: History.empty));
  }

  Future<void> _saveHistory(History h) async {
    final data = _data;
    final current = data?.current;
    if (data == null || current == null) return; // nobody to save for
    await _store.saveHistory(current.id, h);
    state = AsyncData(data.copyWith(history: h));
  }
}

final appDataProvider = AsyncNotifierProvider<AppDataNotifier, AppData>(
  AppDataNotifier.new,
);

/// Device-level / pre-profile language selection (used on Onboarding, Consent,
/// and Profile Picker before a learner profile is active).
class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.en;

  void set(AppLanguage language) => state = language;
}

final appLanguageProvider = NotifierProvider<AppLanguageNotifier, AppLanguage>(
  AppLanguageNotifier.new,
);

/// Effective UI & curriculum language: follows the active learner profile when
/// one is selected, otherwise the pre-profile [appLanguageProvider] toggle.
final effectiveLanguageProvider = Provider<AppLanguage>((ref) {
  final profile = ref.watch(appDataProvider).value?.current;
  return profile?.language ?? ref.watch(appLanguageProvider);
});
