import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/session/session_state.dart';

void main() {
  test('unauthenticated redirects protected routes to /login', () {
    const session = SessionState(mode: AppMode.unauthenticated);
    expect(guardRoute(session, '/bills'), '/login');
    expect(guardRoute(session, '/groups'), '/login');
    expect(guardRoute(session, '/login'), isNull);
    expect(guardRoute(session, '/guest-home'), isNull);
  });

  test('guestOffline allows bills/search/stats and blocks account-only routes',
      () {
    const session = SessionState(
      mode: AppMode.guestOffline,
      userId: 'guest_0001',
    );
    expect(guardRoute(session, '/bills'), isNull);
    expect(guardRoute(session, '/bills/new'), isNull);
    expect(guardRoute(session, '/search'), isNull);
    expect(guardRoute(session, '/stats'), isNull);
    expect(guardRoute(session, '/groups'), '/guest-require-login');
    expect(guardRoute(session, '/debts'), '/guest-require-login');
    expect(guardRoute(session, '/notifications'), '/guest-require-login');
    expect(guardRoute(session, '/bills/123/claims'), '/guest-require-login');
    expect(guardRoute(session, '/bills/123/cancel'), '/guest-require-login');
  });

  test('authenticated allows protected routes and redirects /login to /bills',
      () {
    const session = SessionState(
      mode: AppMode.authenticated,
      userId: 'user_1',
    );
    expect(guardRoute(session, '/login'), '/bills');
    expect(guardRoute(session, '/groups'), isNull);
    expect(guardRoute(session, '/debts'), isNull);
    expect(guardRoute(session, '/notifications'), isNull);
  });
}
