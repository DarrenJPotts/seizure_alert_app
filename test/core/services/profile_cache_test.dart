import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';

void main() {
  test(
    'profile cache refreshes explicitly and invalidates after writes',
    () async {
      final db = FakeFirebaseFirestore();
      final service = FirestoreService(db);
      await db
          .collection('users')
          .doc('a')
          .set(
            UserDto(
              uid: 'a',
              email: 'a@example.com',
              displayName: 'Before',
            ).toMap(),
          );
      expect((await service.getUser('a')).data!.displayName, 'Before');
      await db.collection('users').doc('a').update({'displayName': 'Remote'});
      expect((await service.getUser('a')).data!.displayName, 'Before');
      expect(
        (await service.getUser('a', forceRefresh: true)).data!.displayName,
        'Remote',
      );
      await service.updateProfileFields('a', {'displayName': 'Saved'});
      expect((await service.getUser('a')).data!.displayName, 'Saved');
      service.clearReadCache();
      await db.collection('users').doc('a').delete();
      expect((await service.getUser('a')).isSuccess, isFalse);
    },
  );
}
