// ignore_for_file: must_call_super
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/alert_detail_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/caregiver/incoming_alert_view.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/caregiver/view_models/incoming_alert_view_model.dart';
import 'package:seizure_app/features/home/widgets/look_out_home.dart';

/// Records which alert the incoming-alert screen asked for. The detail never
/// arrives, so the screen stays on its loading state with no timers running.
class _CaregiverService extends Fake implements CaregiverService {
  final List<String> requested = <String>[];

  @override
  Future<ResultDto<AlertDetailDto>> getAlertDetail(String alertId) {
    requested.add(alertId);
    return Completer<ResultDto<AlertDetailDto>>().future;
  }
}

class _Caregiver extends CaregiverViewModel {
  _Caregiver(super.service);
  @override
  void onInit() {}
}

/// Receiving alerts must not depend on the tab shell. With SOS off on this
/// phone, an alert from someone this user looks out for still opens the
/// full-screen incoming alert, whether from a notification (which opens the
/// route) or from Home's "You look out for" card.
void main() {
  late _CaregiverService service;

  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: true,
    });
    Get.put(AppModeService(await SharedPreferences.getInstance()));
    service =
        Get.put<CaregiverService>(_CaregiverService()) as _CaregiverService;
  });
  tearDown(Get.reset);

  Future<void> pumpApp(WidgetTester tester, {Widget? home}) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        home: home ?? const Scaffold(body: Text('Shell')),
        getPages: <GetPage<dynamic>>[
          GetPage<dynamic>(
            name: AppRoutes.incomingAlert,
            page: () => const IncomingAlertView(),
            binding: IncomingAlertBinding(),
          ),
        ],
      ),
    );
    await tester.pump();
  }

  testWidgets('a notification opens the incoming alert with SOS off', (
    WidgetTester tester,
  ) async {
    expect(Get.find<AppModeService>().sosOnThisPhone, isFalse);
    await pumpApp(tester);

    // What a tapped alert notification does (FirebaseMessagingService and
    // LocalNotificationsService both open this route).
    Get.toNamed<void>('${AppRoutes.incomingAlert}?alertId=alert-1');
    // The loading spinner never settles; pump past the route transition.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(IncomingAlertView), findsOneWidget);
    expect(Get.isRegistered<IncomingAlertViewModel>(), isTrue);
    expect(service.requested, <String>['alert-1']);
  });

  testWidgets('Home with SOS off opens an active SOS in one tap', (
    WidgetTester tester,
  ) async {
    final CaregiverViewModel caregiver = Get.put<CaregiverViewModel>(
      _Caregiver(service),
    );
    caregiver.people.assignAll(<WatchedPersonDto>[
      WatchedPersonDto(
        ownerId: 'owner',
        ownerName: 'Thandi Mokoena',
        contactId: 'contact',
        status: WatchedPersonStatus.sos,
        activeAlertId: 'alert-2',
        lastAlertAt: DateTime.now(),
      ),
    ]);
    caregiver.screenState.value = GenericScreenStates.loaded;

    await pumpApp(
      tester,
      home: Scaffold(body: LookOutHome(onOpenCircle: () {})),
    );
    expect(find.text('Thandi Mokoena'), findsOneWidget);

    await tester.tap(find.text('Open alert'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(IncomingAlertView), findsOneWidget);
    expect(service.requested, <String>['alert-2']);
  });
}
