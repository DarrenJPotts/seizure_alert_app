import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:get/get.dart';
import 'package:seizure_app/core/controllers/firebase_auth_controller/firebase_auth_controller.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/home_widget_service.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => ProfileViewModel(FirestoreService.instance()),
      fenix: true,
    );
  }
}

class ProfileViewModel extends GetxController {
  ProfileViewModel(this._firestoreService);

  final FirestoreService _firestoreService;

  final Rxn<UserDto> user = Rxn<UserDto>();
  final Rx<GenericScreenStates> screenState = GenericScreenStates.initial.obs;
  final Rxn<String> errorMessage = Rxn<String>();
  final RxBool isDeleting = false.obs;
  final RxBool isAddingHomeWidget = false.obs;
  final RxBool isSendingEmailVerification = false.obs;

  bool get emailVerified =>
      FirebaseAuth.instance.currentUser?.emailVerified ?? false;

  String get homeWidgetActionLabel {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Available';
    }
    return isAddingHomeWidget.value ? 'Adding…' : 'Add';
  }

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
  }

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<void> fetchProfile() async {
    if (_uid.isEmpty) {
      errorMessage.value = 'No authenticated user found.';
      screenState.value = GenericScreenStates.error;
      return;
    }

    screenState.value = GenericScreenStates.loading;
    errorMessage.value = null;

    final uid = _uid;
    final ResultDto<UserDto> result = await _firestoreService.getUser(uid);
    if (isClosed || uid != _uid) return;

    if (result.isSuccess) {
      var fetched = result.data!;

      // verifyBeforeUpdateEmail only takes effect once the user confirms the
      // link sent to their new address, so the Firestore copy can lag behind
      // FirebaseAuth's record — reconcile it here if it's drifted.
      final authEmail = FirebaseAuth.instance.currentUser?.email;
      if (authEmail != null && authEmail != fetched.email) {
        final values = fetched.toMap()..['email'] = authEmail;
        fetched = UserDto.fromMap(values);
        await _firestoreService.updateProfileFields(fetched.uid, {
          'email': authEmail,
        });
      }

      if (isClosed || uid != _uid) return;
      user.value = fetched;
      screenState.value = GenericScreenStates.loaded;
    } else {
      errorMessage.value = result.error ?? 'Failed to load profile.';
      screenState.value = GenericScreenStates.error;
    }
  }

  /// Name and phone, from Profile's Edit sheet. Medical details are saved
  /// from the Medical card and Medications sheets instead.
  Future<bool> updateProfile({
    required String displayName,
    String? phone,
  }) async {
    if (displayName.trim().isEmpty) return false;
    return _updateFields(<String, dynamic>{
      'displayName': displayName.trim(),
      'phone': _clean(phone),
    });
  }

  /// The fields edited in the Medical card sheet. Medications have their own
  /// sheet.
  Future<bool> updateMedicalCard({
    String? bloodType,
    String? seizureType,
    String? emergencyNote,
  }) => _updateFields(<String, dynamic>{
    'bloodType': _clean(bloodType),
    'seizureType': _clean(seizureType),
    'emergencyNote': _clean(emergencyNote),
  });

  /// The medication list shown on the medical card. Reminders keep their own
  /// list; see the Medications sheet.
  Future<bool> updateMedications(List<String> medications) {
    final List<String> clean = medications
        .map((String m) => m.trim())
        .where((String m) => m.isNotEmpty)
        .toList();
    return _updateFields(<String, dynamic>{
      'medications': clean.isEmpty ? null : clean,
    });
  }

  static String? _clean(String? value) {
    final String? t = value?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<bool> _updateFields(Map<String, dynamic> fields) async {
    final current = user.value;
    if (current == null) return false;
    final result = await _firestoreService.updateProfileFields(
      current.uid,
      fields,
    );
    if (isClosed || current.uid != _uid) return result.isSuccess;
    if (result.isSuccess) {
      user.value = UserDto.fromMap({...current.toMap(), ...fields});
      // Home loads the profile once; without this its greeting kept the old
      // name, and its medical card item stayed unticked, until a restart.
      if (Get.isRegistered<HomeViewModel>() &&
          !Get.isPrepared<HomeViewModel>()) {
        Get.find<HomeViewModel>().user.value = user.value;
      }
    }
    return result.isSuccess;
  }

  Future<void> addHomeWidget() async {
    if (kIsWeb || !Get.isRegistered<HomeWidgetService>()) {
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      showAppSnackbar(
        'Add the widget',
        'Touch and hold the Home Screen, tap +, then choose Seizure Alert.',
      );
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android ||
        isAddingHomeWidget.value) {
      return;
    }

    isAddingHomeWidget.value = true;
    try {
      final supported = await Get.find<HomeWidgetService>().requestPin();
      if (!supported) {
        showAppSnackbar(
          'Widget unavailable',
          'Add the widget from your launcher widget menu.',
        );
      }
    } catch (error) {
      showAppSnackbar(
        'Widget not added',
        'Open your launcher widget menu and try again.',
      );
    } finally {
      isAddingHomeWidget.value = false;
    }
  }

  Future<void> sendEmailVerification() async {
    if (isSendingEmailVerification.value) return;

    isSendingEmailVerification.value = true;
    try {
      final result = await FirebaseAuthController.instance()
          .sendEmailVerification();
      if (result.isSuccess) {
        await FirebaseAuth.instance.currentUser?.reload();
        showAppSnackbar(
          emailVerified ? 'Email verified' : 'Verification sent',
          emailVerified
              ? 'Your email address is verified.'
              : 'Open the link in your email, then return to Profile.',
        );
      } else {
        showAppSnackbar(
          'Verification unavailable',
          result.error ?? 'Try again later.',
        );
      }
    } finally {
      isSendingEmailVerification.value = false;
    }
  }

  Future<ResultDto<void>> changeEmail({
    required String newEmail,
    required String password,
  }) {
    return FirebaseAuthController.instance().changeEmail(
      newEmail: newEmail,
      password: password,
    );
  }

  Future<ResultDto<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return FirebaseAuthController.instance().changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<ResultDto<void>> deleteAccount(String password) async {
    isDeleting.value = true;
    final result = await FirebaseAuthController.instance().deleteAccount(
      password,
    );
    isDeleting.value = false;
    return result;
  }
}
