import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppModeService extends GetxService {
  AppModeService(this._prefs);

  static AppModeService instance() => Get.find<AppModeService>();

  final SharedPreferences _prefs;

  /// True when SOS is off on this phone ("SOS on this phone" in Profile).
  /// The stored key keeps its old caregiver-mode name. With SOS off the tabs
  /// are Home, SOS, Circle and Profile (Daily log is hidden).
  late final RxBool caregiverMode = RxBool(
    _prefs.getBool(SharedPrefKeys.caregiverMode) ?? false,
  );

  bool get sosOnThisPhone => !caregiverMode.value;

  /// Tells the server whether SOS is on, so a paired watch can show its
  /// SOS-off face. Set at app start; null in tests. Failures are logged and
  /// never block the local change.
  Future<void> Function(bool sosEnabled)? syncSosEnabled;

  late final RxBool onboardingCompleted = RxBool(
    _prefs.getBool(SharedPrefKeys.onboardingCompleted) ?? false,
  );
  late final RxBool hideCompletedSetup = RxBool(
    _prefs.getBool(SharedPrefKeys.hideCompletedSetup) ?? false,
  );

  /// Whether this person has been asked "Do you need SOS yourself?" after
  /// joining someone's Circle. Asked once, so a patient who also looks out
  /// for someone is not asked again on every invite code.
  late final RxBool askedSosAfterInvite = RxBool(
    _prefs.getBool(SharedPrefKeys.askedSosAfterInvite) ?? false,
  );

  Future<void> setAskedSosAfterInvite(bool value) async {
    if (askedSosAfterInvite.value == value) return;
    askedSosAfterInvite.value = value;
    await _write(SharedPrefKeys.askedSosAfterInvite, value);
  }

  Future<void> setHideCompletedSetup(bool value) async {
    hideCompletedSetup.value = value;
    await _write(SharedPrefKeys.hideCompletedSetup, value);
  }

  void resetSessionPreferences() {
    caregiverMode.value = false;
    onboardingCompleted.value = false;
    hideCompletedSetup.value = false;
    askedSosAfterInvite.value = false;
  }

  Future<AppModeService> init() async => this;

  Future<void> setOnboardingCompleted(bool value) async {
    if (onboardingCompleted.value == value) return;
    onboardingCompleted.value = value;
    await _write(SharedPrefKeys.onboardingCompleted, value);
  }

  Future<void> setCaregiverMode(bool value) async {
    if (caregiverMode.value == value) return;
    caregiverMode.value = value;
    await _write(SharedPrefKeys.caregiverMode, value);
    final sync = syncSosEnabled;
    if (sync != null) {
      // Not awaited: offline, a Firestore write only completes once the
      // server has it.
      unawaited(
        Future<void>.sync(() => sync(!value)).catchError((Object e) {
          debugPrint('[AppModeService] Could not sync SOS setting: $e');
        }),
      );
    }
  }

  Future<void> _write(String key, bool value) async {
    try {
      await _prefs.setBool(key, value);
    } catch (e) {
      debugPrint('[AppModeService] Could not persist $key: $e');
    }
  }
}
