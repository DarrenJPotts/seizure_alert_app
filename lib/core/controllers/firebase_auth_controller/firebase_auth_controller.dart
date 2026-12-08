import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/helpers/password_rules.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/local_notifications_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';

class FirebaseAuthController extends GetxController {
  FirebaseAuthController({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static FirebaseAuthController instance() =>
      Get.isRegistered<FirebaseAuthController>()
      ? Get.find<FirebaseAuthController>()
      : Get.put<FirebaseAuthController>(
          FirebaseAuthController(),
          permanent: true,
        );

  final FirebaseAuth _auth;
  StreamSubscription<User?>? _userDataSubscription;
  final Rxn<User> user = Rxn<User>();
  final RxBool isLoggedIn = false.obs;

  @override
  void onInit() {
    super.onInit();

    _userDataSubscription = _auth.userChanges().listen((firebaseUser) async {
      if (firebaseUser != null) {
        user.value = firebaseUser;
        isLoggedIn.value = true;
      } else {
        if (isLoggedIn.value) {
          user.value = null;
          isLoggedIn.value = false;
          if (Get.key.currentState != null) {
            Get.offAllNamed(AppRoutes.login);
          }
        }
      }
    });
  }

  @override
  void onClose() {
    _userDataSubscription?.cancel();
    super.onClose();
  }

  Future<ResultDto<User>> signIn(String email, String password) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      user.value = credential.user;
      isLoggedIn.value = true;

      _storeUser();

      return ResultDto.success(credential.user!);
    } on FirebaseAuthException catch (e) {
      String errorMessage;

      switch (e.code) {
        case 'user-disabled':
          errorMessage = 'This account has been disabled';
          break;
        case 'too-many-requests':
          errorMessage = 'Too many attempts. Try again later';
          break;
        case 'network-request-failed':
          errorMessage = 'Network error. Check your connection';
          break;
        default:
          errorMessage = 'Invalid email or password. Please try again.';
      }

      return ResultDto.failure(errorMessage);
    } catch (e) {
      return ResultDto.failure('An unexpected error occurred');
    }
  }

  Future<void> registerUser(String emailAddress, String password) async {
    if (_auth.currentUser != null &&
        Get.isRegistered<FirebaseMessagingService>()) {
      await Get.find<FirebaseMessagingService>().prepareForSignOut();
    }
    await _clearData();
    await _auth.signOut();
    final UserCredential credential = await _auth
        .createUserWithEmailAndPassword(
          email: emailAddress,
          password: password,
        );
    try {
      await credential.user?.sendEmailVerification();
    } catch (_) {
      // The account exists. Verification can be resent from settings.
      showAppSnackbar(
        'Account created',
        'Verification email could not be sent. Resend it from settings.',
      );
    }
  }

  Future<ResultDto<void>> sendPasswordReset(String email) async {
    final String address = email.trim();
    if (!GetUtils.isEmail(address)) {
      return ResultDto.failure('Enter a valid email address.');
    }

    try {
      await _auth.sendPasswordResetEmail(email: address);
      return ResultDto.success(null);
    } on FirebaseAuthException catch (error) {
      return switch (error.code) {
        'too-many-requests' => ResultDto.failure(
          'Too many attempts. Try again later.',
        ),
        'network-request-failed' => ResultDto.failure(
          'Network error. Check your connection.',
        ),
        _ => ResultDto.failure('Could not send the reset email. Try again.'),
      };
    } catch (_) {
      return ResultDto.failure('Could not send the reset email. Try again.');
    }
  }

  Future<ResultDto<void>> sendEmailVerification() async {
    try {
      final User? firebaseUser = _auth.currentUser;
      if (firebaseUser == null) {
        return ResultDto.failure('No authenticated user found.');
      }
      await firebaseUser.reload();
      if (_auth.currentUser?.emailVerified == true) {
        return ResultDto.success(null);
      }
      await _auth.currentUser!.sendEmailVerification();
      return ResultDto.success(null);
    } on FirebaseAuthException catch (error) {
      return switch (error.code) {
        'too-many-requests' => ResultDto.failure(
          'Too many attempts. Try again later.',
        ),
        'network-request-failed' => ResultDto.failure(
          'Network error. Check your connection.',
        ),
        _ => ResultDto.failure('Could not send verification. Try again.'),
      };
    } catch (_) {
      return ResultDto.failure('Could not send verification. Try again.');
    }
  }

  Future<void> signOut() async {
    try {
      if (Get.isRegistered<FirebaseMessagingService>()) {
        await Get.find<FirebaseMessagingService>().prepareForSignOut();
      }
    } catch (_) {
      showAppSnackbar(
        'Could not sign out',
        'Connect to the internet and try again to disconnect alerts from this device.',
      );
      return;
    }
    await _clearData();
    await _auth.signOut();
    Get.offAllNamed(AppRoutes.login);
  }

  Future<ResultDto<void>> deleteAccount(String password) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) {
        return ResultDto.failure('No authenticated user found.');
      }

      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: password,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      final deleteResult = await CaregiverService.instance().deleteMyData();
      if (!deleteResult.isSuccess) {
        return ResultDto.failure(
          'Could not delete your data. Nothing was removed — please try again.',
        );
      }

      try {
        await firebaseUser.delete();
      } on FirebaseAuthException catch (e) {
        debugPrint('[Auth] Data deleted but account removal failed: ${e.code}');
        return ResultDto.failure(
          'Your data was deleted, but the account itself could not be '
          'removed. Check your connection and try again.',
        );
      }
      await _clearData();
      Get.offAllNamed(AppRoutes.login);

      return ResultDto.success(null);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return ResultDto.failure('Incorrect password. Please try again.');
        case 'too-many-requests':
          return ResultDto.failure('Too many attempts. Try again later.');
        case 'network-request-failed':
          return ResultDto.failure('Network error. Check your connection.');
        default:
          return ResultDto.failure(
            'Could not delete account. Please try again.',
          );
      }
    } catch (_) {
      return ResultDto.failure('An unexpected error occurred.');
    }
  }

  Future<ResultDto<void>> changeEmail({
    required String newEmail,
    required String password,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) {
        return ResultDto.failure('No authenticated user found.');
      }

      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: password,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      await firebaseUser.verifyBeforeUpdateEmail(newEmail.trim());

      return ResultDto.success(null);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return ResultDto.failure('Incorrect password. Please try again.');
        case 'email-already-in-use':
          return ResultDto.failure(
            'That email is already in use by another account.',
          );
        case 'invalid-email':
          return ResultDto.failure('Enter a valid email address.');
        case 'requires-recent-login':
          return ResultDto.failure(
            'Please sign out and sign back in, then try again.',
          );
        case 'too-many-requests':
          return ResultDto.failure('Too many attempts. Try again later.');
        case 'network-request-failed':
          return ResultDto.failure('Network error. Check your connection.');
        default:
          return ResultDto.failure('Could not update email. Please try again.');
      }
    } catch (_) {
      return ResultDto.failure('An unexpected error occurred.');
    }
  }

  Future<ResultDto<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) {
        return ResultDto.failure('No authenticated user found.');
      }

      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: currentPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      await firebaseUser.updatePassword(newPassword);

      return ResultDto.success(null);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return ResultDto.failure('Current password is incorrect.');
        case 'weak-password':
          return ResultDto.failure(
            'New password is too weak. Use at least '
            '${PasswordRules.minLength} characters.',
          );
        case 'requires-recent-login':
          return ResultDto.failure(
            'Please sign out and sign back in, then try again.',
          );
        case 'too-many-requests':
          return ResultDto.failure('Too many attempts. Try again later.');
        case 'network-request-failed':
          return ResultDto.failure('Network error. Check your connection.');
        default:
          return ResultDto.failure(
            'Could not update password. Please try again.',
          );
      }
    } catch (_) {
      return ResultDto.failure('An unexpected error occurred.');
    }
  }

  Future<void> _storeUser() async {
    final SharedPreferences sharedPreferences =
        await SharedPreferences.getInstance();

    final User? currentUser = user.value;
    if (currentUser == null) return;

    final userMap = {
      'uid': currentUser.uid,
      'email': currentUser.email,
      'displayName': currentUser.displayName,
      'photoURL': currentUser.photoURL,
    };

    sharedPreferences.setString(
      SharedPrefKeys.currentUser,
      jsonEncode(userMap),
    );
  }

  Future<Map<String, dynamic>?> getStoredUser() async {
    final SharedPreferences sharedPreferences =
        await SharedPreferences.getInstance();
    final String? userJson = sharedPreferences.getString(
      SharedPrefKeys.currentUser,
    );
    if (userJson == null) return null;
    return jsonDecode(userJson) as Map<String, dynamic>;
  }

  Future<void> _clearData() async {
    if (Get.isRegistered<LocalNotificationsService>()) {
      await Get.find<LocalNotificationsService>().clearMedicationReminders();
    }
    final SharedPreferences sharedPreferences =
        await SharedPreferences.getInstance();
    // The theme is a choice about this phone, not the account. Clearing it
    // flipped the app back to the system theme after the next restart.
    final String? themeMode = sharedPreferences.getString(
      SharedPrefKeys.themeMode,
    );
    await sharedPreferences.clear();
    if (themeMode != null) {
      await sharedPreferences.setString(SharedPrefKeys.themeMode, themeMode);
    }
    if (Get.isRegistered<AppModeService>()) {
      Get.find<AppModeService>().resetSessionPreferences();
    }
    if (Get.isRegistered<CircleInviteService>()) {
      Get.find<CircleInviteService>().clearCache();
    }
    if (Get.isRegistered<CaregiverService>()) {
      Get.find<CaregiverService>().invalidateWatchList();
    }
    if (Get.isRegistered<FirestoreService>()) {
      Get.find<FirestoreService>().clearReadCache();
    }
    user.value = null;
    isLoggedIn.value = false;
  }
}
