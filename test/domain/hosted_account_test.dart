import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/hosted_account.dart';

void main() {
  test(
    'an account is called by its nickname, and by its address until it has one',
    () {
      const named = Account(
        id: 'user-1',
        email: 'ada@example.com',
        nickname: '岛屿来信',
      );
      const unnamed = Account(id: 'user-2', email: 'bo@example.com');

      expect(named.name, '岛屿来信');
      expect(unnamed.name, 'bo@example.com');
    },
  );
}
