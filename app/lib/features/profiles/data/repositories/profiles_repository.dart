import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ecu_profile.dart';

class ProfilesRepository {
  static const _profilesKey = 'ecu_profiles_v1';
  static const _activeProfileIdKey = 'ecu_active_profile_id_v1';

  Future<List<EcuProfile>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profilesKey);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];

    return decoded
        .whereType<Map>()
        .map((item) => EcuProfile.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<String?> loadActiveProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeProfileIdKey);
  }

  Future<void> saveProfiles(List<EcuProfile> profiles, {String? activeProfileId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _profilesKey,
      jsonEncode(profiles.map((profile) => profile.toJson()).toList()),
    );
    if (activeProfileId == null || activeProfileId.isEmpty) {
      await prefs.remove(_activeProfileIdKey);
    } else {
      await prefs.setString(_activeProfileIdKey, activeProfileId);
    }
  }
}
