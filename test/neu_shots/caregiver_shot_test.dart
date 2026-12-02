// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_detail_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/caregiver/incoming_alert_view.dart';
import 'package:seizure_app/features/caregiver/responding_view.dart';
import 'package:seizure_app/features/caregiver/view_models/incoming_alert_view_model.dart';
import 'package:seizure_app/features/caregiver/view_models/responding_view_model.dart';
import '../support/fixtures.dart';
import '../support/neu_shot.dart';

class _Service extends Fake implements CaregiverService {}

class _Incoming extends IncomingAlertViewModel {
  _Incoming() : super('review', _Service());
  @override
  void onInit() {}
}

class _Responding extends RespondingViewModel {
  _Responding() : super('review', _Service());
  @override
  void onInit() {}
}

AlertDetailDto _detail() {
  final data = Fixtures.alertDetailMap();
  final alert = Map<String, dynamic>.from(data['alert'] as Map);
  alert.remove('latitude');
  alert.remove('longitude');
  data['alert'] = alert;
  return AlertDetailDto.fromMap(data);
}

void main() {
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    for (final responding in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'caregiver neumorphic responding=$responding dark=$dark scale=$scale',
          (tester) async {
            Get.testMode = true;
            if (responding) {
              final vm = Get.put<RespondingViewModel>(_Responding());
              vm.detail.value = _detail();
              vm.screenState.value = GenericScreenStates.loaded;
            } else {
              final vm = Get.put<IncomingAlertViewModel>(_Incoming());
              vm.detail.value = _detail();
              vm.screenState.value = GenericScreenStates.loaded;
            }
            final screen = MediaQuery(
              data: MediaQueryData(
                size: const Size(390, 844),
                textScaler: TextScaler.linear(scale),
                padding: const EdgeInsets.only(top: 24, bottom: 24),
              ),
              child: responding
                  ? const RespondingView()
                  : const IncomingAlertView(),
            );
            tester.view.physicalSize = const Size(390, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await tester.pumpWidget(
              GetMaterialApp(
                theme: dark
                    ? AppTheme.darkFor(AppDesignStyle.neumorphic)
                    : AppTheme.lightFor(AppDesignStyle.neumorphic),
                home: screen,
              ),
            );
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull);
            final theme = Theme.of(tester.element(find.byType(Scaffold).first));
            expect(theme.extension<AppDesign>()!.neumorphic, isTrue);
            if (!responding) expect(find.text("I'm on my way"), findsOneWidget);
            if (neuShotsEnabled && scale == 1) {
              await neuShot(
                tester,
                responding ? 'caregiver-responding' : 'caregiver-incoming',
                screen,
                dark: dark,
              );
            }
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }
}
