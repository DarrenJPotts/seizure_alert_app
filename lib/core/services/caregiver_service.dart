import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/helpers/session_cache.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/alert_detail_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';

class CaregiverService {
  CaregiverService(
    this._functions, {
    String? Function()? currentUid,
    Future<WatchListDto> Function()? loadWatchList,
  }) : _currentUid = currentUid,
       _loadWatchList = loadWatchList;
  final String? Function()? _currentUid;
  final Future<WatchListDto> Function()? _loadWatchList;
  String? get _uid => _currentUid != null
      ? _currentUid()
      : FirebaseAuth.instance.currentUser?.uid;
  String? _cacheOwner;
  int _cacheGeneration = 0;

  static CaregiverService instance() => Get.isRegistered<CaregiverService>()
      ? Get.find<CaregiverService>()
      : Get.put(CaregiverService(FirebaseFunctions.instance));

  final FirebaseFunctions _functions;

  final _watchCache = SessionCache<WatchListDto>(
    ttl: const Duration(seconds: 30),
  );
  final _historyCache = SessionCache<List<AlertDto>>(
    ttl: const Duration(seconds: 30),
  );
  DateTime? get watchListUpdatedAt =>
      _cacheOwner == _uid ? _watchCache.updatedAt(_uid ?? '') : null;

  // Persist membership only: live SOS, location and activity are never restored
  // as current facts after a restart.
  Future<WatchListDto?> restoreMembership() async {
    final owner = _uid;
    if (owner == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('circle_membership_v1');
      if (raw == null || _uid != owner) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['uid'] != owner) return null;
      return WatchListDto(
        people: (data['people'] as List).map((item) {
          final m = Map<String, dynamic>.from(item as Map);
          return WatchedPersonDto(
            ownerId: m['ownerId'],
            ownerName: m['ownerName'],
            contactId: m['contactId'],
            status: WatchedPersonStatus.unknown,
          );
        }).toList(),
        recentActivity: [],
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveMembership(String owner, WatchListDto list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_uid != owner) return;
      final encoded = jsonEncode({
        'uid': owner,
        'people': [
          for (final p in list.people)
            {
              'ownerId': p.ownerId,
              'ownerName': p.ownerName,
              'contactId': p.contactId,
            },
        ],
      });
      await prefs.setString('circle_membership_v1', encoded);
      if (_uid != owner && prefs.getString('circle_membership_v1') == encoded) {
        await prefs.remove('circle_membership_v1');
      }
    } catch (_) {
      /* Storage failure must not block fresh server data. */
    }
  }

  Future<ResultDto<WatchListDto>> getPeopleIWatch({
    bool forceRefresh = false,
  }) async {
    final owner = _uid;
    if (owner == null) return ResultDto.failure('Sign in required.');
    if (_cacheOwner != owner) {
      invalidateWatchList();
      _cacheOwner = owner;
    }
    final generation = _cacheGeneration;
    return _watchCache.read(owner, () async {
      try {
        final WatchListDto watchList;
        if (_loadWatchList != null) {
          watchList = await _loadWatchList();
        } else {
          final result = await _functions
              .httpsCallable('getPeopleIWatch')
              .call();
          watchList = WatchListDto.fromMap(
            Map<String, dynamic>.from(result.data as Map),
          );
        }
        if (_uid != owner || _cacheGeneration != generation) {
          return ResultDto.failure('Session changed. Refresh your watch list.');
        }
        await _saveMembership(owner, watchList);
        if (_uid != owner || _cacheGeneration != generation) {
          return ResultDto.failure('Session changed. Refresh your watch list.');
        }
        return ResultDto.success(watchList);
      } catch (e) {
        return ResultDto.failure(e.toString());
      }
    }, forceRefresh: forceRefresh);
  }

  void invalidateWatchList() {
    _cacheGeneration++;
    _cacheOwner = null;
    _watchCache.clear();
    _historyCache.clear();
  }

  Future<ResultDto<AlertDetailDto>> getAlertDetail(String alertId) async {
    try {
      final result = await _functions
          .httpsCallable(
            'getAlertDetail',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
          )
          .call({'alertId': alertId});
      final data = Map<String, dynamic>.from(result.data as Map);
      return ResultDto.success(AlertDetailDto.fromMap(data));
    } on FirebaseFunctionsException catch (e) {
      // The bare code, so callers can tell "this alert is gone" from
      // "could not reach the server".
      return ResultDto.failure(e.code);
    } catch (e) {
      return ResultDto.failure(e.toString());
    }
  }

  Future<ResultDto<List<AlertDto>>> getAlertHistory({
    bool forceRefresh = false,
  }) async {
    final owner = _uid;
    if (owner == null) return ResultDto.failure('Sign in required.');
    if (_cacheOwner != owner) {
      invalidateWatchList();
      _cacheOwner = owner;
    }
    final generation = _cacheGeneration;
    return _historyCache.read(owner, () async {
      try {
        final result = await _functions
            .httpsCallable('getCaregiverAlertHistory')
            .call();
        final data = Map<String, dynamic>.from(result.data as Map);
        final rawAlerts = data['alerts'] as List? ?? const <dynamic>[];
        final alerts = rawAlerts
            .map(
              (item) =>
                  AlertDto.fromMap(Map<String, dynamic>.from(item as Map)),
            )
            .toList();
        if (_uid != owner || _cacheGeneration != generation) {
          return ResultDto.failure('Session changed. Refresh your history.');
        }
        return ResultDto.success(alerts);
      } catch (e) {
        return ResultDto.failure(e.toString());
      }
    }, forceRefresh: forceRefresh);
  }

  Future<ResultDto<void>> deleteMyData() async {
    try {
      await _functions.httpsCallable('deleteMyData').call();
      _historyCache.clear();
      return ResultDto.success(null);
    } catch (e) {
      return ResultDto.failure(e.toString());
    }
  }

  Future<ResultDto<void>> submitAlertResponse({
    required String alertId,
    bool? responding,
    String? note,
  }) async {
    try {
      await _functions.httpsCallable('submitAlertResponse').call(
        <String, dynamic>{
          'alertId': alertId,
          'responding': ?responding,
          'note': ?note,
        },
      );
      _historyCache.clear();
      return ResultDto.success(null);
    } catch (e) {
      return ResultDto.failure(e.toString());
    }
  }

  Future<ResultDto<bool>> nudgeResponder({
    required String alertId,
    required String targetResponderId,
  }) async {
    try {
      final result = await _functions.httpsCallable('nudgeResponder').call({
        'alertId': alertId,
        'targetResponderId': targetResponderId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return ResultDto.success(data['delivered'] as bool? ?? false);
    } catch (e) {
      return ResultDto.failure(e.toString());
    }
  }
}
