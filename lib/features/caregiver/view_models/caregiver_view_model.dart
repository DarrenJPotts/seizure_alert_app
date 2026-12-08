import 'package:flutter/widgets.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';

class CaregiverViewModel extends GetxController with WidgetsBindingObserver {
  CaregiverViewModel(this._caregiverService);

  final CaregiverService _caregiverService;
  Worker? _notifications;
  bool _refreshAgain = false;

  final RxList<WatchedPersonDto> people = <WatchedPersonDto>[].obs;
  final RxList<WatchActivityDto> recentActivity = <WatchActivityDto>[].obs;
  final Rx<GenericScreenStates> screenState = GenericScreenStates.initial.obs;
  final RxBool watchListRefreshing = false.obs;
  final RxBool watchListRefreshFailed = false.obs;

  /// When the list last came back from the server. A cached watch list can be
  /// 30s old and a caregiver cannot otherwise tell.
  final Rxn<DateTime> lastUpdatedAt = Rxn<DateTime>();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (Get.isRegistered<FirebaseMessagingService>()) {
      _notifications = ever(
        Get.find<FirebaseMessagingService>().lastNotification,
        (_) {
          loadPeopleIWatch(forceRefresh: true);
        },
      );
    }
    loadPeopleIWatch();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) loadPeopleIWatch();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _notifications?.dispose();
    super.onClose();
  }

  Future<void> loadPeopleIWatch({bool forceRefresh = false}) async {
    if (isClosed) return;
    if (watchListRefreshing.value) {
      _refreshAgain = _refreshAgain || forceRefresh;
      return;
    }

    watchListRefreshing.value = true;
    if (screenState.value == GenericScreenStates.initial) {
      WatchListDto? restored;
      try {
        restored = await _caregiverService.restoreMembership();
      } catch (_) {
        /* Cache is optional. */
      }
      if (isClosed) return;
      if (restored != null) {
        people.assignAll(restored.people);
        screenState.value = people.isEmpty
            ? GenericScreenStates.empty
            : GenericScreenStates.loaded;
      }
    }
    watchListRefreshFailed.value = false;
    if (screenState.value == GenericScreenStates.initial) {
      screenState.value = GenericScreenStates.loading;
    }

    try {
      final result = await _caregiverService.getPeopleIWatch(
        forceRefresh: forceRefresh,
      );
      if (isClosed) return;
      if (!result.isSuccess || result.data == null) {
        watchListRefreshFailed.value = true;
        if (people.isEmpty) screenState.value = GenericScreenStates.error;
        return;
      }

      people.value = result.data!.people;
      recentActivity.value = result.data!.recentActivity;
      lastUpdatedAt.value = _caregiverService.watchListUpdatedAt;
      screenState.value = people.isEmpty
          ? GenericScreenStates.empty
          : GenericScreenStates.loaded;
    } catch (_) {
      if (isClosed) return;
      watchListRefreshFailed.value = true;
      if (people.isEmpty) screenState.value = GenericScreenStates.error;
    } finally {
      if (!isClosed) {
        watchListRefreshing.value = false;
        if (_refreshAgain) {
          _refreshAgain = false;
          await loadPeopleIWatch(forceRefresh: true);
        }
      }
    }
  }

  List<WatchedPersonDto> get sortedPeople {
    final List<WatchedPersonDto> sorted = people.toList();
    sorted.sort(
      (WatchedPersonDto a, WatchedPersonDto b) =>
          _urgency(a).compareTo(_urgency(b)),
    );
    return sorted;
  }

  int _urgency(WatchedPersonDto person) => switch (person.status) {
    WatchedPersonStatus.sos => 0,
    WatchedPersonStatus.headsUp => 1,
    WatchedPersonStatus.monitoring => 2,
    WatchedPersonStatus.unknown => 3,
  };
}
