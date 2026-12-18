import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/profiles_repository.dart';
import '../../../control/domain/providers/control_providers.dart';
import '../../../maps/domain/providers/maps_providers.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../models/ecu_profile.dart';

class ProfilesState {
  const ProfilesState({
    required this.profiles,
    required this.activeProfileId,
    required this.ecuActiveProfile,
    required this.isLoaded,
  });

  final List<EcuProfile> profiles;
  final String? activeProfileId;
  final EcuProfile? ecuActiveProfile;
  final bool isLoaded;

  EcuProfile? get activeProfile {
    if (activeProfileId == null) return null;
    for (final profile in profiles) {
      if (profile.id == activeProfileId) return profile;
    }
    return null;
  }

  ProfilesState copyWith({
    List<EcuProfile>? profiles,
    String? activeProfileId,
    bool clearActiveProfileId = false,
    EcuProfile? ecuActiveProfile,
    bool clearEcuActiveProfile = false,
    bool? isLoaded,
  }) {
    return ProfilesState(
      profiles: profiles ?? this.profiles,
      activeProfileId: clearActiveProfileId
          ? null
          : (activeProfileId ?? this.activeProfileId),
      ecuActiveProfile: clearEcuActiveProfile
          ? null
          : (ecuActiveProfile ?? this.ecuActiveProfile),
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

final profilesProvider =
    StateNotifierProvider<ProfilesNotifier, ProfilesState>((ref) {
  final notifier = ProfilesNotifier(
    ref,
    ref.watch(profilesRepositoryProvider),
  );
  notifier.load();
  return notifier;
});

class ProfilesNotifier extends StateNotifier<ProfilesState> {
  ProfilesNotifier(this._ref, this._repository)
      : super(const ProfilesState(
          profiles: [],
          activeProfileId: null,
          ecuActiveProfile: null,
          isLoaded: false,
        ));

  final Ref _ref;
  final ProfilesRepository _repository;

  Future<void> load() async {
    final profiles = await _repository.loadProfiles();
    final activeProfileId = await _repository.loadActiveProfileId();
    state = ProfilesState(
      profiles: profiles,
      activeProfileId: profiles.any((profile) => profile.id == activeProfileId)
          ? activeProfileId
          : null,
      ecuActiveProfile: state.ecuActiveProfile,
      isLoaded: true,
    );
  }

  Future<void> saveCurrentProfile({
    required String name,
    String? description,
  }) async {
    final maps = _ref.read(mapsProvider);
    final controlSettings = _ref.read(controlSettingsProvider);
    final profile = EcuProfile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      description: _normalizeDescription(description),
      isSentToEcu: false,
      sentToEcuAt: null,
      controlSettings: controlSettings,
      injectionMap: maps.injectionMap,
      ignitionMap: maps.ignitionMap,
      afrMap: maps.afrMap,
      turboPwmMap: maps.turboPwmMap,
      updatedAt: DateTime.now(),
    );

    final profiles = [...state.profiles, profile];
    state = state.copyWith(
      profiles: profiles,
      activeProfileId: profile.id,
      ecuActiveProfile: state.ecuActiveProfile,
      isLoaded: true,
    );
    await _persist();
  }

  Future<void> updateProfile(EcuProfile profile) async {
    final updated = state.profiles
        .map(
          (item) => item.id == profile.id
              ? profile.copyWith(
                  updatedAt: DateTime.now(),
                  clearSentToEcu: true,
                  clearSentToEcuAt: true,
                )
              : item,
        )
        .toList();
    state = state.copyWith(profiles: updated, isLoaded: true);
    await _persist();
  }

  Future<EcuProfile?> duplicateProfile(String profileId, {String? name}) async {
    EcuProfile? source;
    for (final profile in state.profiles) {
      if (profile.id == profileId) {
        source = profile;
        break;
      }
    }
    if (source == null) return null;

    final duplicate = source.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name ?? '${source.name} copia',
      clearSentToEcu: true,
      clearSentToEcuAt: true,
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      profiles: [...state.profiles, duplicate],
      ecuActiveProfile: state.ecuActiveProfile,
      isLoaded: true,
    );
    await _persist();
    return duplicate;
  }

  Future<void> renameProfile(
    String profileId, {
    required String name,
    String? description,
  }) async {
    final updated = state.profiles
        .map(
          (profile) => profile.id == profileId
              ? profile.copyWith(
                  name: name,
                  description: _normalizeDescription(description),
                  clearDescription: _normalizeDescription(description) == null,
                  clearSentToEcu: true,
                  clearSentToEcuAt: true,
                  updatedAt: DateTime.now(),
                )
              : profile,
        )
        .toList();
    state = state.copyWith(profiles: updated, isLoaded: true);
    await _persist();
  }

  Future<void> applyProfile(String profileId) async {
    EcuProfile? selected;
    for (final profile in state.profiles) {
      if (profile.id == profileId) {
        selected = profile;
        break;
      }
    }
    if (selected == null) return;

    _ref
        .read(controlSettingsProvider.notifier)
        .update(selected.controlSettings);
    _ref.read(mapsProvider.notifier).replaceAll(
          injectionMap: selected.injectionMap,
          ignitionMap: selected.ignitionMap,
          afrMap: selected.afrMap,
          turboPwmMap: selected.turboPwmMap,
        );

    state = state.copyWith(activeProfileId: selected.id, isLoaded: true);
    await _persist();
  }

  void setEcuActiveProfile(EcuProfile profile) {
    state = state.copyWith(ecuActiveProfile: profile, isLoaded: true);
  }

  Future<void> markProfileSentToEcu(
      String profileId, EcuProfile ecuProfile) async {
    final updated = state.profiles.map(
      (profile) {
        if (profile.id == profileId) {
          return profile.copyWith(
            isSentToEcu: true,
            sentToEcuAt: DateTime.now(),
            clearSentToEcu: false,
            clearSentToEcuAt: false,
            updatedAt: DateTime.now(),
          );
        }
        return profile.copyWith(
          clearSentToEcu: true,
          clearSentToEcuAt: true,
        );
      },
    ).toList();
    state = state.copyWith(
      profiles: updated,
      activeProfileId: profileId,
      ecuActiveProfile: ecuProfile,
      isLoaded: true,
    );
    await _persist();
  }

  Future<void> deleteProfile(String profileId) async {
    final remaining =
        state.profiles.where((profile) => profile.id != profileId).toList();
    final clearActive = state.activeProfileId == profileId;
    state = state.copyWith(
      profiles: remaining,
      clearActiveProfileId: clearActive,
      ecuActiveProfile: state.ecuActiveProfile,
      isLoaded: true,
    );
    await _persist();
  }

  Future<void> _persist() async {
    await _repository.saveProfiles(
      state.profiles,
      activeProfileId: state.activeProfileId,
    );
  }

  String? _normalizeDescription(String? description) {
    final trimmed = description?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
