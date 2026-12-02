import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';

class CircleInviteViewModel extends GetxController {
  CircleInviteViewModel(this._circleInviteService);

  final CircleInviteService _circleInviteService;
  final TextEditingController codeController = TextEditingController();
  final Rxn<CircleInvitePreview> preview = Rxn<CircleInvitePreview>();
  final RxBool isLoading = false.obs;
  final RxBool isResponding = false.obs;
  final RxnString errorMessage = RxnString();

  /// A code passed in by onboarding: someone who signed up with an invite
  /// code lands here to see who sent it and accept or decline.
  @override
  void onInit() {
    super.onInit();
    final Object? args = Get.arguments;
    final Object? code = args is Map ? args['code'] : null;
    if (code is String && code.trim().isNotEmpty) {
      codeController.text = code.trim();
      lookUpCode();
    }
  }

  Future<void> lookUpCode() async {
    if (isLoading.value) return;
    if (!RegExp(r'^\d{6}$').hasMatch(codeController.text.trim())) {
      errorMessage.value = 'Enter the 6-digit invite code.';
      return;
    }
    isLoading.value = true;
    errorMessage.value = null;
    preview.value = null;
    final result = await _circleInviteService.previewCircleInvite(
      code: codeController.text.trim(),
    );
    isLoading.value = false;
    if (result.isSuccess) {
      preview.value = result.data;
    } else {
      errorMessage.value = 'Code is invalid, expired, or already used.';
    }
  }

  Future<void> respond(bool accept) async {
    final CircleInvitePreview? invite = preview.value;
    if (isResponding.value || invite == null) return;
    isResponding.value = true;
    final result = await _circleInviteService.respondToCircleInvite(
      code: codeController.text.trim(),
      accept: accept,
    );
    isResponding.value = false;
    if (result.isSuccess) {
      // Whoever opened this screen learns whose Circle was joined, so Circle
      // can ask "Do you need SOS yourself?" once.
      Get.back<String>(result: accept ? invite.senderName : null);
      showAppSnackbar(
        accept ? 'Invite accepted' : 'Invite declined',
        accept
            ? "You'll now receive their alerts."
            : "You won't be added to their circle.",
      );
    } else {
      errorMessage.value =
          'This code is no longer available. Ask them to send a new invite.';
      preview.value = null;
    }
  }

  @override
  void onClose() {
    codeController.dispose();
    super.onClose();
  }
}

class CircleInviteBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => CircleInviteViewModel(CircleInviteService.instance()));
  }
}
