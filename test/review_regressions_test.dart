import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/dtos/alert_detail_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/caregiver/view_models/responding_view_model.dart';
import 'support/fixtures.dart';

class _Functions extends Fake implements FirebaseFunctions {}

class _Alerts extends CaregiverService {
  _Alerts() : super(_Functions());
  ResultDto<AlertDetailDto> result = ResultDto.failure('unavailable');
  @override
  Future<ResultDto<AlertDetailDto>> getAlertDetail(String id) async => result;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  testWidgets('a forced Circle refresh during loading runs once afterward', (
    tester,
  ) async {
    final pending = Completer<WatchListDto>();
    var calls = 0;
    final service = CaregiverService(
      _Functions(),
      currentUid: () => 'user',
      loadWatchList: () {
        calls++;
        return calls == 1
            ? pending.future
            : Future.value(WatchListDto(people: [], recentActivity: []));
      },
    );
    final vm = CaregiverViewModel(service);
    final loading = vm.loadPeopleIWatch();
    await tester.pump();
    await vm.loadPeopleIWatch(forceRefresh: true);
    await vm.loadPeopleIWatch(forceRefresh: true);
    pending.complete(WatchListDto(people: [], recentActivity: []));
    await loading;
    expect(calls, 2);
    expect(vm.watchListRefreshFailed.value, isFalse);
    vm.onClose();
  });

  test(
    'live log window is bounded; old months and full export remain available',
    () async {
      final db = FakeFirebaseFirestore();
      final service = FirestoreService(db);
      final now = DateTime.now();
      final old = now.subtract(const Duration(days: 400));
      for (final entry in [
        SeizureLogDto(id: 'recent', userId: 'u', occurredAt: now),
        SeizureLogDto(id: 'old', userId: 'u', occurredAt: old),
      ]) {
        await db.collection('seizureLogs').doc(entry.id).set(entry.toMap());
      }
      expect((await service.watchSeizureLogs('u').first).map((e) => e.id), [
        'recent',
      ]);
      final historical = await service
          .watchSeizureLogWindow(
            'u',
            old.subtract(const Duration(days: 1)),
            old.add(const Duration(days: 1)),
          )
          .first;
      expect(historical.single.id, 'old');
      expect((await service.getSeizureLogsForExport('u')).data!.length, 2);
      await db.collection('seizureLogs').doc('recent').delete();
      expect(
        (await service.watchSeizureLogs('u').first).single.id,
        'old',
        reason: 'last-seizure metric survives outside the recent window',
      );
    },
  );

  testWidgets(
    'failed alert refresh retains details with an explicit stale state and recovers on resume',
    (tester) async {
      final map = Fixtures.alertDetailMap();
      (map['alert'] as Map)['latitude'] = null;
      (map['alert'] as Map)['longitude'] = null;
      final detail = AlertDetailDto.fromMap(map);
      final service = _Alerts()..result = ResultDto.success(detail);
      final vm = Get.put(RespondingViewModel('alert', service));
      await tester.pump();
      expect(vm.detail.value, isNotNull);
      expect(vm.lastConfirmedAt.value, isNotNull);
      service.result = ResultDto.failure('unavailable');
      await vm.reload();
      expect(vm.detail.value, same(detail));
      expect(vm.refreshFailed.value, isTrue);
      expect(vm.alertStatusLabel, 'STATUS NOT CONFIRMED');
      service.result = ResultDto.success(detail);
      vm.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(vm.refreshFailed.value, isFalse);
      await Get.delete<RespondingViewModel>();
    },
  );
}
