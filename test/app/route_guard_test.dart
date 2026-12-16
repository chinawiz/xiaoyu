import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/app/route_guard.dart';

const openToAll = ['/login', '/language'];
const needsLogin = [
  '/',
  '/account',
  '/settings',
  '/edit/new',
  '/call',
  '/history',
];

void main() {
  test(
    'without a login, only the sign-in page and the language can be reached',
    () {
      for (final path in openToAll) {
        expect(guardPath(path, signedIn: false), isNull, reason: path);
      }
      for (final path in needsLogin) {
        expect(guardPath(path, signedIn: false), '/login', reason: path);
      }
    },
  );

  test(
    'signed in, every page can be reached, and the sign-in page leads home',
    () {
      for (final path in [...openToAll, ...needsLogin]) {
        expect(
          guardPath(path, signedIn: true),
          path == '/login' ? '/' : null,
          reason: path,
        );
      }
    },
  );
}
