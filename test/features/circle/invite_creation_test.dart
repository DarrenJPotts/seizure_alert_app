import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Drills extends Fake implements AlertDrillService {}

class _Invites extends Fake implements CircleInviteService {
  final requests = <String, List<Completer<ResultDto<String>>>>{};
  @override
  Future<ResultDto<String>> createCircleInvite({
    required String contactId,
    bool regenerate = false,
  }) {
    final pending = Completer<ResultDto<String>>();
    (requests[contactId] ??= []).add(pending);
    return pending.future;
  }
}

void main() {
  test(
    'duplicate requests share one code and another contact can proceed',
    () async {
      final service = _Invites();
      final vm = ContactsViewModel(_Firestore(), service, _Drills());
      final first = vm.createCircleInvite(contactId: 'a');
      final repeated = vm.createCircleInvite(contactId: 'a');
      final other = vm.createCircleInvite(contactId: 'b');
      expect(identical(first, repeated), isTrue);
      expect(service.requests['a'], hasLength(1));
      expect(service.requests['b'], hasLength(1));
      service.requests['b']!.single.complete(ResultDto.success('654321'));
      expect((await other).data, '654321');
      service.requests['a']!.single.complete(ResultDto.success('012345'));
      expect((await first).data, '012345');
      expect((await repeated).data, '012345');
      expect(vm.invitingContactId.value, isNull);
      vm.onClose();
    },
  );

  test('failed creation releases the request so retry can succeed', () async {
    final service = _Invites();
    final vm = ContactsViewModel(_Firestore(), service, _Drills());
    final first = vm.createCircleInvite(contactId: 'a');
    service.requests['a']!.first.complete(ResultDto.failure('Unavailable'));
    expect((await first).isSuccess, isFalse);
    final retry = vm.createCircleInvite(contactId: 'a');
    expect(service.requests['a'], hasLength(2));
    service.requests['a']!.last.complete(ResultDto.success('123456'));
    expect((await retry).data, '123456');
    expect(vm.invitingContactId.value, isNull);
    vm.onClose();
  });
}
