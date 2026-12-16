/// The pages somebody without a login may still see.
const _openWithoutLogin = {'/login', '/language'};

/// Where a request to show `path` is sent instead, or `null` to show it.
///
/// There is no guest mode. Without a login only the sign-in page and the language can
/// be reached, and whoever is signed in has nothing to do on the sign-in page.
String? guardPath(String path, {required bool signedIn}) {
  if (!signedIn) return _openWithoutLogin.contains(path) ? null : '/login';
  return path == '/login' ? '/' : null;
}
