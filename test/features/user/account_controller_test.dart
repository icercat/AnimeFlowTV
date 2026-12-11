import 'dart:async';

import 'package:anime_flow/core/auth/models/flow_token.dart';
import 'package:anime_flow/features/auth/application/account_provider.dart';
import 'package:anime_flow/features/auth/auth_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anime_flow/core/auth/repository/token_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFlowTokenRepository implements TokenRepository<FlowToken> {
  FlowToken? saved;

  @override
  Future<FlowToken?> getToken() async => saved;

  @override
  Future<void> removeToken() async {
    saved = null;
  }

  @override
  Future<void> saveToken(FlowToken token) async {
    saved = token;
  }
}

FlowToken _token() {
  return FlowToken(
    accessToken: 'access',
    refreshToken: 'refresh',
    tokenType: 'Bearer',
    expiresIn: 3600,
    refreshExpiresIn: 86400,
    sessionId: 'session',
  );
}

void main() {
  group('AccountController', () {
    test('login persists token from email login API', () async {
      final repository = _FakeFlowTokenRepository();
      var loginCalled = false;

      final container = ProviderContainer(overrides: [
        flowTokenRepositoryProvider.overrideWithValue(repository),
        accountControllerProvider
            .overrideWith((ref) => AccountController(ref, emailLogin: ({
                  required String email,
                  required String password,
                  required String platform,
                }) async {
                  loginCalled = true;
                  expect(email, 'user@example.com');
                  expect(password, 'secret');
                  expect(platform, isNotEmpty);
                  return _token();
                })),
      ]);
      addTearDown(container.dispose);

      final token = await container.read(accountControllerProvider).login(
            email: ' user@example.com ',
            password: 'secret',
          );

      expect(loginCalled, isTrue);
      expect(token.accessToken, 'access');
      expect(repository.saved?.refreshToken, 'refresh');
      expect(container.read(authSessionRevisionProvider), 1);
      expect((await container.read(currentFlowTokenProvider.future))?.sessionId,
          'session');
    });

    test('login updates the session while the presence request is pending',
        () async {
      final repository = _FakeFlowTokenRepository();
      final pendingHeartbeat = Completer<void>();
      var heartbeatStarted = false;
      final container = ProviderContainer(overrides: [
        flowTokenRepositoryProvider.overrideWithValue(repository),
        accountControllerProvider.overrideWith((ref) => AccountController(
              ref,
              emailLogin: (
                      {required email,
                      required password,
                      required platform}) async =>
                  _token(),
              heartbeat: () {
                heartbeatStarted = true;
                return pendingHeartbeat.future;
              },
            )),
      ]);
      addTearDown(container.dispose);
      addTearDown(pendingHeartbeat.complete);

      expect(await container.read(isLoggedInProvider.future), isFalse);
      await container
          .read(accountControllerProvider)
          .login(email: 'user@example.com', password: 'secret')
          .timeout(const Duration(seconds: 2));

      expect(heartbeatStarted, isTrue);
      expect(pendingHeartbeat.isCompleted, isFalse);
      expect(await container.read(isLoggedInProvider.future), isTrue);
    });
  });
}
