import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/services/hosted_api.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

import '../../support/offline.dart';

// The shapes below are the ones the hosted service promises in its API contract
// (`contracts/openapi.yaml`). The client under test is generated from that contract;
// these tests check that what goes over the wire, and how answers are read, follow
// it. Every token here is made up.
const session = '3f1c9a52-6b7e-4d0a-9f21-5c8e7d4b1a02';
const user = '9b2d7e41-0c5f-4a3b-8e67-1d2f0a9c5b34';
const login = {
  'access_token': 'test-access',
  'refresh_token': 'test-refresh',
  'session_id': session,
  'expires_in': 900,
  'user': {'id': user, 'email': 'ada@example.com', 'nickname': null},
};
const config = {
  'app': {'min_version': '1.2.0', 'force_update_version': '1.0.0'},
  'features': {
    'purchase': false,
    'text_chat': true,
    'voice_switch_in_call': false,
  },
  'calls': {'max_seconds': 3600, 'min_balance_seconds': 60},
  'max_characters': 5,
  'announcement': {'title': '内测', 'body': '欢迎'},
};

/// One connection to the service, as the test hands it to the client. It notes every
/// request and whether the client closed it.
class Connection extends MemoryAdapter {
  Connection(super.respond, this.overall);
  final List<RequestOptions> overall;
  bool closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) {
    overall.add(options);
    return super.fetch(options, stream, cancelFuture);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

/// What the service answers, by path.
typedef Answers = FutureOr<ResponseBody> Function(RequestOptions request);

/// The service's side of the agreed answers.
Answers agreed(FutureOr<ResponseBody> Function(RequestOptions request) extra) =>
    (request) => switch (request.uri.path) {
      '/v1/auth/codes' => jsonBody({}, 202),
      '/v1/auth/tokens' => jsonBody(login),
      '/v1/auth/refresh' => jsonBody(login),
      '/v1/me' => jsonBody({
        ...login['user']! as Map<String, Object?>,
        'nickname': 'Ada',
      }),
      '/v1/config' => jsonBody(config),
      '/v1/quota' => jsonBody({'available_seconds': 300, 'frozen_seconds': 60}),
      '/v1/auth/sessions/$session' => ResponseBody.fromString('', 204),
      _ => extra(request),
    };

void main() {
  late DateTime now;

  /// A client whose every connection is answered by `respond`, the requests that went
  /// over them, and the connections themselves, in the order they were opened.
  (HostedClient, List<RequestOptions>, List<Connection>) service(
    Answers respond, {
    String baseUrl = 'https://service.test',
  }) {
    final sent = <RequestOptions>[];
    final connections = <Connection>[];
    return (
      HostedClient(
        baseUrl: baseUrl,
        now: () => now,
        connect: () {
          final connection = Connection(respond, sent);
          connections.add(connection);
          return Dio()..httpClientAdapter = connection;
        },
      ),
      sent,
      connections,
    );
  }

  /// The JSON body a request carried.
  Object? body(RequestOptions request) => jsonDecode(request.data as String);

  /// The failure a call ended in, or `null` if it did not fail.
  Future<AppFailure?> failureOf(Future<Object?> call) async {
    try {
      await call;
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  setUp(() => now = DateTime.utc(2026, 1, 1, 12));

  test(
    'asking for a code sends the address, and nothing that names a login',
    () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      await api.requestCode('ada@example.com');

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/v1/auth/codes');
      expect(body(request), {'email': 'ada@example.com'});
      expect(request.contentType, startsWith('application/json'));
      expect(request.headers.containsKey('authorization'), isFalse);
    },
  );

  test(
    'signing in sends the code and reads the login out of the answer',
    () async {
      final (api, sent, _) = service(agreed((_) => jsonBody({}, 500)));

      final tokens = await api.signIn(
        'ada@example.com',
        '042917',
        deviceName: 'Ada 的手机',
      );

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/v1/auth/tokens');
      expect(body(request), {
        'email': 'ada@example.com',
        'code': '042917',
        'device_name': 'Ada 的手机',
      });
      expect(request.headers.containsKey('authorization'), isFalse);
      expect(tokens.accessToken, 'test-access');
      expect(tokens.refreshToken, 'test-refresh');
      expect(tokens.sessionId, session);
      expect(tokens.expiresAt, now.add(const Duration(seconds: 900)));
      expect(tokens.account.id, user);
      expect(tokens.account.email, 'ada@example.com');
      expect(tokens.account.nickname, isNull);
    },
  );

  test(
    'a device name that was not given goes as the contract\'s default',
    () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      await api.signIn('ada@example.com', '042917');

      expect(body(sent.single), {
        'email': 'ada@example.com',
        'code': '042917',
        'device_name': '',
      });
    },
  );

  test('renewing sends the refresh token and reads the new login', () async {
    final (api, sent, _) = service(
      agreed((_) => throw StateError('unexpected')),
    );

    final tokens = await api.refresh('test-refresh');

    expect(sent.single.method, 'POST');
    expect(sent.single.uri.path, '/v1/auth/refresh');
    expect(body(sent.single), {'refresh_token': 'test-refresh'});
    expect(sent.single.headers.containsKey('authorization'), isFalse);
    expect(tokens.accessToken, 'test-access');
    expect(tokens.refreshToken, 'test-refresh');
    expect(tokens.sessionId, session);
    expect(tokens.account.id, user);
  });

  test('calls that need the login carry the access token', () async {
    final (api, sent, _) = service(
      agreed((_) => throw StateError('unexpected')),
    );

    final account = await api.account('test-access');
    final delivered = await api.config('test-access');
    final quota = await api.quota('test-access');
    await api.signOut(session, 'test-access');

    expect(sent.map((request) => '${request.method} ${request.uri.path}'), [
      'GET /v1/me',
      'GET /v1/config',
      'GET /v1/quota',
      'DELETE /v1/auth/sessions/$session',
    ]);
    for (final request in sent) {
      expect(request.headers['authorization'], 'Bearer test-access');
      expect(request.data, isNull);
    }
    expect(account.id, user);
    expect(account.email, 'ada@example.com');
    expect(account.nickname, 'Ada');
    expect(delivered.minVersion, '1.2.0');
    expect(delivered.forceUpdateVersion, '1.0.0');
    expect(delivered.purchaseEnabled, isFalse);
    expect(delivered.textChat, isTrue);
    expect(delivered.voiceSwitchInCall, isFalse);
    expect(delivered.maxCallSeconds, 3600);
    expect(delivered.minBalanceSeconds, 60);
    expect(delivered.maxCharacters, 5);
    expect(delivered.announcementTitle, '内测');
    expect(delivered.announcementBody, '欢迎');
    expect(quota.availableSeconds, 300);
    expect(quota.frozenSeconds, 60);
  });

  test('no announcement reads as none', () async {
    final (api, _, _) = service(
      (_) => jsonBody({...config, 'announcement': null}),
    );

    final delivered = await api.config('test-access');

    expect(delivered.announcementTitle, isNull);
    expect(delivered.announcementBody, isNull);
  });

  test('a refusal is reported by the name the service gives it', () async {
    final cases = [
      ('/v1/auth/tokens', 401, 'codeRejected'),
      ('/v1/auth/tokens', 400, 'emailInvalid'),
      ('/v1/auth/refresh', 401, 'refreshRejected'),
      ('/v1/me', 401, 'unauthorized'),
      ('/v1/auth/sessions/$session', 404, 'notFound'),
      ('/v1/me', 500, 'internal'),
    ];
    for (final (path, status, code) in cases) {
      final (api, _, _) = service((_) => jsonBody({'error': code}, status));

      final refused = switch (path) {
        '/v1/auth/tokens' => api.signIn('ada@example.com', '000000'),
        '/v1/auth/refresh' => api.refresh('test-refresh'),
        '/v1/auth/sessions/$session' => api.signOut(session, 'test-access'),
        _ => api.account('test-access'),
      };

      await expectLater(
        refused,
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', code)
              .having((e) => e.status, 'status', status),
        ),
        reason: '$path answering $status $code',
      );
    }
  });

  test('a refusal with a name this build does not know is reported as unknown', () async {
    // The status is one the contract lists for this call; only the name is new.
    final (api, _, _) = service((_) => jsonBody({'error': 'brandNew'}, 401));

    await expectLater(
      api.account('test-access'),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.code, 'code', 'unknown')
            .having((e) => e.status, 'status', 401),
      ),
    );
  });

  test('an answer that cannot be read is reported as such', () async {
    for (final answer in [
      jsonBody({'unexpected': true}),
      jsonBody('{not json'),
      ResponseBody.fromString(
        '',
        200,
        headers: {
          'content-type': ['application/json'],
        },
      ),
      jsonBody({...login, 'expires_in': '900'}),
    ]) {
      final (api, _, _) = service(
        (request) => switch (request.uri.path) {
          '/v1/auth/tokens' => answer,
          _ => jsonBody({}, 502),
        },
      );

      await expectLater(
        api.signIn('ada@example.com', '042917'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
      );
    }
  });

  test('a failure over a login that cannot be read names no token', () async {
    final (api, _, _) = service(
      (_) => jsonBody({...login, 'refresh_token': 7}),
    );

    final failure = await failureOf(api.signIn('ada@example.com', '042917'));

    expect(
      failure,
      isA<AppFailure>().having((e) => e.code, 'code', 'protocol'),
    );
    expect('$failure', isNot(contains('test-access')));
    expect('$failure', isNot(contains('test-refresh')));
  });

  test(
    'only a refusal that says so counts as the service turning a token away',
    () async {
      // Anything else with that status may come from somewhere between the app and the
      // service, and must not be mistaken for the service ending the login.
      final answers = [
        jsonBody({}, 401),
        jsonBody({'error': null}, 401),
        jsonBody({'message': 'denied'}, 401),
        ResponseBody.fromString('', 401),
        ResponseBody.fromString(
          '<html>401</html>',
          401,
          headers: {
            'content-type': ['text/html'],
          },
        ),
      ];
      for (final answer in answers) {
        final (api, _, _) = service((_) => answer);

        final refused = await failureOf(api.account('test-access'));

        expect(refused, isA<AppFailure>(), reason: 'answering $answer');
        expect(refused?.code, isNot(anyOf('unauthorized', 'refreshRejected')));
      }
      // The two kinds, spelled out: an answer that cannot be read, and one that is not
      // the service's.
      final (unreadable, _, _) = service((_) => jsonBody({}, 401));
      final (notTheService, _, _) = service(
        (_) => ResponseBody.fromString('', 401),
      );
      await expectLater(
        unreadable.account('test-access'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
      );
      await expectLater(
        notTheService.account('test-access'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
      );
    },
  );

  test(
    'a status the contract does not list for a call reads as not reaching it',
    () async {
      for (final answer in [
        jsonBody({}, 502),
        jsonBody({'error': 'slowDown'}, 429),
        ResponseBody.fromString(
          '<html>Bad gateway</html>',
          502,
          headers: {
            'content-type': ['text/html'],
          },
        ),
        ResponseBody.fromString('', 503),
        ResponseBody.fromString(
          '<html>Sign in to the network</html>',
          200,
          headers: {
            'content-type': ['text/html'],
          },
        ),
      ]) {
        final (api, _, _) = service((_) => answer);

        await expectLater(
          api.account('test-access'),
          throwsA(
            isA<AppFailure>()
                .having((e) => e.code, 'code', 'network')
                .having((e) => e.status, 'status', isNull),
          ),
        );
      }
    },
  );

  test('a service that cannot be reached is a network failure', () async {
    final (api, _, _) = service(
      (_) => throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/v1/me'),
        reason: 'refused',
      ),
    );

    await expectLater(
      api.account('test-access'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
    );
  });

  test(
    'a client opened by a build that names no service says so on every call',
    () async {
      for (final api in [HostedClient.open(), HostedClient.open(baseUrl: '')]) {
        await expectLater(
          api.account('test-access'),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'serviceNotConfigured',
            ),
          ),
        );
      }
    },
  );

  test('with no address for the service, a call says so rather than blaming the network', () async {
    var opened = 0;
    final api = HostedClient(
      baseUrl: '',
      now: () => now,
      connect: () {
        opened++;
        return Dio();
      },
    );

    await expectLater(
      api.requestCode('ada@example.com'),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'serviceNotConfigured'),
      ),
    );
    await expectLater(
      api.account('test-access'),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'serviceNotConfigured'),
      ),
    );

    expect(opened, 0, reason: 'there is nowhere to connect to');
  });

  group('characters and assets (the contract 角色 group)', () {
    const roleId = 'f1e2d3c4-b5a6-4788-9900-aabbccddeeff';
    const imageId = '11223344-5566-4778-899a-bbccddeeff00';
    const avatarId = '9aa2b3c4-d5e6-4f78-8901-223344556677';

    /// A character as the contract's Character schema spells it. Optional
    /// fields the service has no value for may be left out entirely.
    Map<String, Object?> roleJson([
      Map<String, Object?> overrides = const {},
    ]) => {
      'id': roleId,
      'revision': 3,
      'name': '小遇',
      'summary': 'A quiet moment.',
      'prompt': 'A kind companion.',
      'opening_prompt': 'hello',
      'action_style': 'gentle',
      'voice': {'provider': 'qwen_omni', 'voice_id': 'Serena'},
      'image_id': imageId,
      'avatar_id': avatarId,
      'avatar_status': 'success',
      'official_character_id': null,
      ...overrides,
    };

    const voice = VoiceSelection(VoiceProvider.qwenOmni, 'Serena');

    /// The drafts the create call is tried with.
    CharacterDraft draft([String avatarId = avatarId]) => CharacterDraft(
      name: '小遇',
      summary: 'A quiet moment.',
      prompt: 'A kind companion.',
      openingPrompt: 'hello',
      actionStyle: 'gentle',
      voice: voice,
      avatarId: avatarId,
    );

    test('the character list is read into the app characters', () async {
      final (api, sent, _) = service(
        agreed(
          (request) => request.uri.path == '/v1/characters'
              ? jsonBody({
                  'characters': [roleJson()],
                })
              : throw StateError('unexpected'),
        ),
      );

      final roles = await api.characters('test-access');

      expect(sent.single.method, 'GET');
      expect(sent.single.uri.path, '/v1/characters');
      expect(sent.single.data, isNull);
      expect(sent.single.headers['authorization'], 'Bearer test-access');
      expect(roles, hasLength(1));
      final role = roles.single;
      expect(role.id, roleId);
      expect(role.revision, 3);
      expect(role.name, '小遇');
      expect(role.summary, 'A quiet moment.');
      expect(role.prompt, 'A kind companion.');
      expect(role.openingPrompt, 'hello');
      expect(role.actionStyle, 'gentle');
      expect(role.voice.provider, VoiceProvider.qwenOmni);
      expect(role.voice.id, 'Serena');
      expect(role.imageId, imageId);
      expect(role.avatarId, avatarId);
      expect(role.assetStatus, AssetStatuses.success);
      expect(role.officialCharacterId, isEmpty);
    });

    test(
      'optional character fields the service leaves out read as empty',
      () async {
        final (api, _, _) = service(
          agreed(
            (request) => jsonBody({
              'characters': [
                roleJson()
                  ..remove('summary')
                  ..remove('opening_prompt')
                  ..remove('action_style')
                  ..remove('image_id')
                  ..remove('avatar_id'),
              ],
            }),
          ),
        );

        final role = (await api.characters('test-access')).single;

        expect(role.summary, isEmpty);
        expect(role.openingPrompt, isEmpty);
        expect(role.actionStyle, isEmpty);
        expect(role.imageId, isEmpty);
        expect(role.avatarId, isEmpty);
      },
    );

    test(
      'creating sends the contract snake_case body, leaving unset fields out',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/characters'
                ? jsonBody(roleJson({'avatar_status': 'created'}))
                : throw StateError('unexpected'),
          ),
        );

        final created = await api.createCharacter('test-access', draft());

        final request = sent.single;
        expect(request.method, 'POST');
        expect(request.uri.path, '/v1/characters');
        expect(body(request), {
          'name': '小遇',
          'summary': 'A quiet moment.',
          'prompt': 'A kind companion.',
          'opening_prompt': 'hello',
          'action_style': 'gentle',
          'voice': {'provider': 'qwen_omni', 'voice_id': 'Serena'},
          'avatar_id': avatarId,
        });
        expect(created.id, roleId);
        expect(created.assetStatus, AssetStatuses.created);
      },
    );

    test(
      'a draft with an official source and nothing else sends that source',
      () async {
        final (api, sent, _) = service(
          agreed(
            (_) => jsonBody(
              roleJson({
                'avatar_id': null,
                'official_character_id': 'official-1',
              }),
            ),
          ),
        );

        await api.createCharacter(
          'test-access',
          const CharacterDraft(
            name: '小遇',
            prompt: 'A kind companion.',
            voice: voice,
            officialCharacterId: 'official-1',
          ),
        );

        expect(body(sent.single), {
          'name': '小遇',
          'prompt': 'A kind companion.',
          'voice': {'provider': 'qwen_omni', 'voice_id': 'Serena'},
          'official_character_id': 'official-1',
        });
      },
    );

    test('one character is read back by its id', () async {
      final (api, sent, _) = service(agreed((request) => jsonBody(roleJson())));

      final role = await api.character('test-access', roleId);

      expect(sent.single.method, 'GET');
      expect(sent.single.uri.path, '/v1/characters/$roleId');
      expect(role.id, roleId);
    });

    test('a patch sends only what changed, under the contract keys', () async {
      final (api, sent, _) = service(
        agreed((request) => jsonBody(roleJson({'name': '改名'}))),
      );

      final saved = await api.updateCharacter(
        'test-access',
        roleId,
        const CharacterPatch(name: '改名', officialCharacterId: 'official-x'),
      );

      final request = sent.single;
      expect(request.method, 'PATCH');
      expect(request.uri.path, '/v1/characters/$roleId');
      // Sparse: only the set field goes out. The official source has no edit
      // field in the contract and is never sent, whatever the patch carries.
      expect(body(request), {'name': '改名'});
      expect(saved.name, '改名');
    });

    test('a voice patch goes out as one group under voice_id', () async {
      final (api, sent, _) = service(agreed((_) => jsonBody(roleJson())));

      await api.updateCharacter(
        'test-access',
        roleId,
        const CharacterPatch(
          voice: VoiceSelection(VoiceProvider.doubao, 'en_female_stokie'),
        ),
      );

      expect(body(sent.single), {
        'voice': {'provider': 'doubao', 'voice_id': 'en_female_stokie'},
      });
    });

    test('deleting sends nothing but the path', () async {
      final (api, sent, _) = service(
        agreed(
          (request) => request.uri.path == '/v1/characters/$roleId'
              ? ResponseBody.fromString('', 204)
              : throw StateError('unexpected'),
        ),
      );

      await api.deleteCharacter('test-access', roleId);

      expect(sent.single.method, 'DELETE');
      expect(sent.single.uri.path, '/v1/characters/$roleId');
      expect(sent.single.data, isNull);
    });

    test('a picture goes out as raw bytes, typed by its file header', () async {
      const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3];
      const jpeg = [0xFF, 0xD8, 0xFF, 0xE0, 9, 9];
      final webp = [...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits, 1, 2];
      for (final (bytes, type) in [
        (png, 'image/png'),
        (jpeg, 'image/jpeg'),
        (webp, 'image/webp'),
      ]) {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/images'
                ? jsonBody({
                    'id': imageId,
                    'format': 'png',
                    'byte_size': bytes.length,
                  })
                : throw StateError('unexpected'),
          ),
        );

        final kept = await api.uploadImage(
          'test-access',
          name: 'photo.png',
          bytes: bytes,
        );

        final request = sent.single;
        expect(request.method, 'POST');
        expect(request.uri.path, '/v1/images');
        expect(request.contentType, type, reason: bytes.toString());
        expect(request.data, isA<Uint8List>());
        expect(List<int>.from(request.data as List), bytes);
        expect(kept, imageId);
      }
    });

    test('bytes that name no accepted format never leave the device', () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      await expectLater(
        api.uploadImage(
          'test-access',
          name: 'clip.gif',
          bytes: 'GIF89a'.codeUnits,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'imageInvalid'),
        ),
      );
      expect(sent, isEmpty);
    });

    test(
      'creating an avatar names the uploaded image and reads the receipt',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/avatars'
                ? jsonBody({'avatar_id': avatarId, 'status': 'created'})
                : throw StateError('unexpected'),
          ),
        );

        final receipt = await api.createAvatar('test-access', imageId);

        expect(sent.single.method, 'POST');
        expect(sent.single.uri.path, '/v1/avatars');
        expect(body(sent.single), {'image_id': imageId});
        expect(receipt.avatarId, avatarId);
        // The receipt is never taken as readiness (CHAR-03); the word passes through.
        expect(receipt.status, AssetStatuses.created);
      },
    );

    test(
      'the avatar status carries the failure reason the service gives',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/avatars/$avatarId'
                ? jsonBody({
                    'avatar_id': avatarId,
                    'status': 'failed',
                    'failure_reason': '遮挡',
                  })
                : throw StateError('unexpected'),
          ),
        );

        final report = await api.avatarStatus('test-access', avatarId);

        expect(sent.single.method, 'GET');
        expect(sent.single.uri.path, '/v1/avatars/$avatarId');
        expect(report.avatarId, avatarId);
        expect(report.status, AssetStatuses.failed);
        expect(report.failureReason, '遮挡');
      },
    );

    test('a status without a failure reason reads as none', () async {
      final (api, _, _) = service(
        agreed(
          (_) => jsonBody({
            'avatar_id': avatarId,
            'status': 'processing',
            'failure_reason': null,
          }),
        ),
      );

      final report = await api.avatarStatus('test-access', avatarId);

      expect(report.status, AssetStatuses.processing);
      expect(report.failureReason, isEmpty);
    });

    test(
      'the official catalog and the voice catalog arrive with their versions',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => switch (request.uri.path) {
              '/v1/official-characters' => jsonBody({
                'version': 'ov-1',
                'items': [
                  {
                    'id': 'official-1',
                    'name': '官方形象',
                    'description': '预建',
                    'image_url': 'https://service.test/ov.png',
                  },
                ],
              }),
              '/v1/voices' => jsonBody({
                'version': 'voices-1',
                'voices': [
                  {
                    'provider': 'doubao',
                    'voice_id': 'en_female_stokie',
                    'name': '稳声',
                    'description': '叙述',
                    'languages': '英语',
                    'language_summary': '英语',
                    'trial_url': 'https://service.test/t.mp3',
                  },
                ],
              }),
              _ => throw StateError('unexpected'),
            },
          ),
        );

        final official = await api.officialCharacters('test-access');
        final voices = await api.voices('test-access');

        expect(sent.map((r) => r.uri.path), [
          '/v1/official-characters',
          '/v1/voices',
        ]);
        expect(official.version, 'ov-1');
        expect(official.items.single.id, 'official-1');
        expect(official.items.single.name, '官方形象');
        expect(official.items.single.description, '预建');
        expect(official.items.single.imageUrl, 'https://service.test/ov.png');
        expect(voices.version, 'voices-1');
        final option = voices.voices.single;
        expect(option.provider, VoiceProvider.doubao);
        expect(option.id, 'en_female_stokie');
        expect(option.name, '稳声');
        expect(option.description, '叙述');
        expect(option.languages, '英语');
        expect(option.languageSummary, '英语');
        expect(option.trialUrl, 'https://service.test/t.mp3');
      },
    );

    test('a refusal is reported by the name the contract gave it', () async {
      final cases = [
        ('/v1/characters', 400, 'tooManyCharacters'),
        ('/v1/characters/$roleId', 404, 'notFound'),
        ('/v1/images', 413, 'imageTooLarge'),
        ('/v1/avatars', 503, 'platformUnavailable'),
        ('/v1/avatars/$avatarId', 503, 'platformUnavailable'),
        ('/v1/voices', 401, 'unauthorized'),
        ('/v1/official-characters', 500, 'internal'),
      ];
      for (final (path, status, code) in cases) {
        final (api, _, _) = service((_) => jsonBody({'error': code}, status));

        final refused = switch (path) {
          '/v1/characters' => api.createCharacter('test-access', draft()),
          '/v1/characters/$roleId' => api.character('test-access', roleId),
          '/v1/images' => api.uploadImage(
            'test-access',
            name: 'photo.png',
            bytes: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
          ),
          '/v1/avatars' => api.createAvatar('test-access', imageId),
          '/v1/avatars/$avatarId' => api.avatarStatus('test-access', avatarId),
          '/v1/voices' => api.voices('test-access'),
          _ => api.officialCharacters('test-access'),
        };

        await expectLater(
          refused,
          throwsA(
            isA<AppFailure>()
                .having((e) => e.code, 'code', code)
                .having((e) => e.status, 'status', status),
          ),
          reason: '$path answering $status $code',
        );
      }
    });

    test(
      'an answer the shape of which the contract does not promise is protocol',
      () async {
        final cases = [
          // A character without the status the contract requires.
          jsonBody({
            'characters': [roleJson()..remove('avatar_status')],
          }, 200),
          // A status word the contract has not promised (the generated model
          // folds it into `unknown`).
          jsonBody({
            'characters': [
              roleJson({'avatar_status': 'sorta-done'}),
            ],
          }, 200),
          // An empty character id is not a usable answer.
          jsonBody({
            'characters': [
              roleJson({'id': ''}),
            ],
          }, 200),
        ];
        for (final answer in cases) {
          final (api, _, _) = service((_) => answer);

          await expectLater(
            api.characters('test-access'),
            throwsA(
              isA<AppFailure>().having((e) => e.code, 'code', 'protocol'),
            ),
          );
        }
        // A provider word the contract does not list reads the same way.
        final (api, _, _) = service(
          (_) => jsonBody({
            'version': 'v',
            'voices': [
              {
                'provider': 'openai',
                'voice_id': 'x',
                'name': '',
                'description': '',
                'languages': '',
                'language_summary': '',
                'trial_url': '',
              },
            ],
          }),
        );
        await expectLater(
          api.voices('test-access'),
          throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
        );
      },
    );

    test(
      'the new calls refuse to run against a build with no service address',
      () async {
        for (final call in [
          () => HostedClient.open().characters('t'),
          () => HostedClient.open().createCharacter('t', draft()),
          () => HostedClient.open().character('t', roleId),
          () => HostedClient.open().updateCharacter(
            't',
            roleId,
            const CharacterPatch(),
          ),
          () => HostedClient.open().deleteCharacter('t', roleId),
          () => HostedClient.open().uploadImage('t', name: 'a', bytes: [0x89]),
          () => HostedClient.open().createAvatar('t', imageId),
          () => HostedClient.open().avatarStatus('t', avatarId),
          () => HostedClient.open().officialCharacters('t'),
          () => HostedClient.open().voices('t'),
        ]) {
          await expectLater(
            call(),
            throwsA(
              isA<AppFailure>().having(
                (e) => e.code,
                'code',
                'serviceNotConfigured',
              ),
            ),
          );
        }
      },
    );
  });

  group('calls (the contract 通话 group)', () {
    const callId = 'aa1b2c3d-4e5f-4a1b-8c9d-0e1f2a3b4c5d';
    const roleId = 'f1e2d3c4-b5a6-4788-9900-aabbccddeeff';

    /// The RTC join facts exactly as the contract spells them: four strings,
    /// the user id in the precise form the platform signed.
    Map<String, Object?> rtc([Map<String, Object?> overrides = const {}]) => {
      'app_id': 'agora-app',
      'channel_id': 'call-$callId',
      'user_id': 'u_9f8e7d6c',
      'token': 'agora-token',
      ...overrides,
    };

    /// A call as the creation answer carries it.
    Map<String, Object?> callJson([
      Map<String, Object?> overrides = const {},
    ]) => {
      'id': callId,
      'character_id': roleId,
      'status': 'prepared',
      'rtc': rtc(),
      'ticket': 'one-time-ticket',
      'ticket_expires_at': '2026-01-01T12:01:00Z',
      'deadline_at': '2026-01-01T13:00:00Z',
      'created_at': '2026-01-01T12:00:00Z',
      ...overrides,
    };

    /// A call as the detail answer spells it: state and settlement.
    Map<String, Object?> detailJson([
      Map<String, Object?> overrides = const {},
    ]) => {
      'id': callId,
      'character_id': roleId,
      'status': 'settled',
      'end_reason': 'user_end',
      'vidu_end_reason': null,
      'billed_seconds': 312,
      'deducted_seconds': 300,
      'uncovered_seconds': 12,
      'deadline_at': '2026-01-01T13:00:00Z',
      'created_at': '2026-01-01T12:00:00Z',
      ...overrides,
    };

    test(
      'creating sends character and idempotency key, reads call and ticket',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/calls'
                ? jsonBody(callJson(), 201)
                : throw StateError('unexpected'),
          ),
        );

        final opening = await api.createCall(
          'test-access',
          characterId: roleId,
          idempotencyKey: 'key-1',
        );

        final request = sent.single;
        expect(request.method, 'POST');
        expect(request.uri.path, '/v1/calls');
        expect(body(request), {
          'character_id': roleId,
          'idempotency_key': 'key-1',
        });
        expect(request.headers['authorization'], 'Bearer test-access');
        expect(opening.callId, callId);
        expect(opening.status, 'prepared');
        expect(opening.rtc, rtc());
        for (final key in ['app_id', 'channel_id', 'user_id', 'token']) {
          expect(opening.rtc[key], isA<String>(), reason: key);
        }
        expect(opening.ticket, 'one-time-ticket');
        expect(opening.ticketExpiresAt, now.add(const Duration(minutes: 1)));
        expect(opening.deadlineAt, DateTime.utc(2026, 1, 1, 13));
        expect(opening.createdAt, now);
        expect(opening.repeated, isFalse, reason: '201 is a fresh creation');
      },
    );

    test(
      'a repeated idempotency key reads as the same call, never a new one',
      () async {
        final (api, sent, _) = service(
          agreed((request) => jsonBody(callJson({'ticket': null}), 200)),
        );

        final opening = await api.createCall(
          'test-access',
          characterId: roleId,
          idempotencyKey: 'key-1',
        );

        expect(opening.repeated, isTrue, reason: 'HTTP 200 replays the call');
        expect(opening.callId, callId);
        expect(opening.ticket, isNull, reason: 'a replay hands out no ticket');
      },
    );

    test(
      'creation refusals are reported by the name the service gives',
      () async {
        final cases = [
          (400, 'invalidRequest'),
          (400, 'characterNotReady'),
          (400, 'insufficientQuota'),
          (409, 'callActive'),
          (429, 'platformBusy'),
          (404, 'notFound'),
          (401, 'unauthorized'),
          (500, 'internal'),
        ];
        for (final (status, code) in cases) {
          final (api, _, _) = service((_) => jsonBody({'error': code}, status));

          await expectLater(
            api.createCall(
              'test-access',
              characterId: roleId,
              idempotencyKey: 'k',
            ),
            throwsA(
              isA<AppFailure>()
                  .having((e) => e.code, 'code', code)
                  .having((e) => e.status, 'status', status),
            ),
            reason: '$status $code',
          );
        }
      },
    );

    test('one call is read back and ended by its id in the path', () async {
      final (api, sent, _) = service(
        agreed((request) => jsonBody(detailJson())),
      );

      final status = await api.callDetail('test-access', callId);
      final ended = await api.endCall('test-access', callId);

      expect(sent.map((r) => '${r.method} ${r.uri.path}'), [
        'GET /v1/calls/$callId',
        'POST /v1/calls/$callId/end',
      ]);
      expect(sent.last.data, isNull, reason: 'ending carries no body');
      expect(status.callId, callId);
      expect(status.status, 'settled');
      expect(status.endReason, 'user_end');
      expect(status.billedSeconds, 312);
      expect(status.deductedSeconds, 300);
      expect(status.uncoveredSeconds, 12);
      expect(status.deadlineAt, DateTime.utc(2026, 1, 1, 13));
      expect(status.finished, isTrue);
      expect(ended.status, 'settled');
    });

    test(
      'a call that has not settled carries no end reason or billing',
      () async {
        final (api, _, _) = service(
          agreed(
            (_) => jsonBody(
              detailJson({
                'status': 'active',
                'end_reason': null,
                'billed_seconds': null,
              }),
            ),
          ),
        );

        final status = await api.callDetail('test-access', callId);

        expect(status.open, isTrue);
        expect(status.finished, isFalse);
        expect(status.endReason, isNull);
        expect(status.billedSeconds, isNull);
      },
    );

    test('the reconnect ticket is minted by the call id, read once', () async {
      final (api, sent, _) = service(
        agreed(
          (request) => request.uri.path == '/v1/calls/$callId/ticket'
              ? jsonBody({
                  'ticket': 'next-ticket',
                  'ticket_expires_at': '2026-01-01T12:01:00Z',
                })
              : throw StateError('unexpected'),
        ),
      );

      final ticket = await api.callTicket('test-access', callId);

      expect(sent.single.method, 'POST');
      expect(sent.single.uri.path, '/v1/calls/$callId/ticket');
      expect(ticket.ticket, 'next-ticket');
      expect(ticket.expiresAt, now.add(const Duration(minutes: 1)));
    });

    test('an ended call refuses the reconnect ticket by its name', () async {
      final (api, _, _) = service((_) => jsonBody({'error': 'callEnded'}, 409));

      await expectLater(
        api.callTicket('test-access', callId),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'callEnded')),
      );
    });

    test(
      'transcripts are read ascending, with the paging cursor kept out',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/calls/$callId/messages'
                ? jsonBody({
                    'messages': [
                      {'seq': 3, 'speaker': 'user', 'content': '你好'},
                      {'seq': 4, 'speaker': 'assistant', 'content': '你好呀'},
                    ],
                    'next_cursor': null,
                  })
                : throw StateError('unexpected'),
          ),
        );

        final lines = await api.callMessages(
          'test-access',
          callId,
          after: 2,
          limit: 50,
        );

        expect(sent.single.uri.queryParameters, {'after': '2', 'limit': '50'});
        expect(lines, hasLength(2));
        expect(lines.first.seq, 3);
        expect(lines.first.speaker, 'user');
        expect(lines.first.content, '你好');
        expect(lines.last.speaker, 'assistant');
      },
    );

    test(
      'the history page reads newest first with its older-page cursor',
      () async {
        final (api, sent, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/calls'
                ? jsonBody({
                    'calls': [detailJson()],
                    'next_cursor': '2026-01-01T12:00:00Z',
                  })
                : throw StateError('unexpected'),
          ),
        );

        final page = await api.callHistory(
          'test-access',
          before: DateTime.utc(2026, 1, 2),
          limit: 20,
        );

        expect(sent.single.uri.queryParameters, {
          'before': '2026-01-02T00:00:00.000Z',
          'limit': '20',
        });
        expect(page.calls.single.callId, callId);
        expect(page.nextCursor, '2026-01-01T12:00:00Z');
      },
    );

    test(
      'a detail answer that cannot be read is protocol, not success',
      () async {
        for (final answer in [
          jsonBody({'unexpected': true}),
          jsonBody(detailJson()..remove('uncovered_seconds')),
          jsonBody(detailJson()..remove('status')),
          jsonBody('{not json'),
        ]) {
          final (api, _, _) = service((_) => answer);

          await expectLater(
            api.callDetail('test-access', callId),
            throwsA(
              isA<AppFailure>().having((e) => e.code, 'code', 'protocol'),
            ),
          );
        }
      },
    );

    test(
      'the new calls refuse to run against a build with no service address',
      () async {
        for (final call in [
          () => HostedClient.open().createCall(
            't',
            characterId: roleId,
            idempotencyKey: 'k',
          ),
          () => HostedClient.open().callDetail('t', callId),
          () => HostedClient.open().endCall('t', callId),
          () => HostedClient.open().callTicket('t', callId),
          () => HostedClient.open().callMessages('t', callId),
          () => HostedClient.open().callHistory('t'),
        ]) {
          await expectLater(
            call(),
            throwsA(
              isA<AppFailure>().having(
                (e) => e.code,
                'code',
                'serviceNotConfigured',
              ),
            ),
          );
        }
      },
    );
  });

  group('connections', () {
    test('are opened when first needed and kept', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      expect(connections, isEmpty);
      await api.requestCode('ada@example.com');
      await api.signIn('ada@example.com', '042917');
      await api.refresh('test-refresh');
      expect(connections, hasLength(1));
      expect(connections.single.closed, isFalse);

      await api.account('test-access');
      await api.config('test-access');
      await api.quota('test-access');
      await api.signOut(session, 'test-access');
      expect(connections, hasLength(2), reason: 'one more, for the login');
      expect(connections.every((c) => !c.closed), isTrue);
    });

    test('for the login are not handed to calls that carry no token', () async {
      final (api, sent, _) = service(agreed((_) => throw StateError('x')));

      await api.account('test-access');
      await api.requestCode('ada@example.com');

      expect(sent.last.headers.containsKey('authorization'), isFalse);
    });

    test('a new access token gets its own, and the one for the old token is closed', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      await api.account('first');
      await api.quota('first');
      await api.config('second');
      await api.account('second');

      expect(connections, hasLength(2));
      expect(connections.first.closed, isTrue);
      expect(connections.last.closed, isFalse);
      expect(
        connections.first.requests.map((r) => r.headers['authorization']),
        everyElement('Bearer first'),
      );
      expect(
        connections.last.requests.map((r) => r.headers['authorization']),
        everyElement('Bearer second'),
      );
    });

    test('repeat calls do not keep opening connections', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      for (var i = 0; i < 5; i++) {
        await api.account('test-access');
      }

      expect(connections, hasLength(1));
    });
  });

  group('account changes and the quota ledger', () {
    test('a nickname rides PATCH /v1/me as the body, and reads back', () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      final account = await api.updateAccount('test-access', nickname: '岛屿来信');

      final request = sent.single;
      expect(request.method, 'PATCH');
      expect(request.uri.path, '/v1/me');
      expect(request.headers['authorization'], 'Bearer test-access');
      expect(body(request), {'nickname': '岛屿来信'});
      expect(account.nickname, 'Ada');
    });

    test(
      'no nickname and an empty one both clear the field, not the name',
      () async {
        final (api, sent, _) = service(
          agreed((_) => throw StateError('unexpected')),
        );

        await api.updateAccount('test-access');
        await api.updateAccount('test-access', nickname: '');

        expect(sent, hasLength(2));
        expect(body(sent[0]), {'nickname': null});
        expect(body(sent[1]), {'nickname': null});
      },
    );

    test('a named refusal of the profile update keeps its name', () async {
      // A bare answer table, not `agreed`: its /v1/me branch would take this
      // request before the refusal could.
      final (api, _, _) = service(
        (request) => jsonBody({'error': 'invalidRequest'}, 400),
      );

      final failure = await failureOf(
        api.updateAccount('test-access', nickname: '太长的一个名字'),
      );
      expect(failure?.code, 'invalidRequest');
    });

    test('closing the account is DELETE /v1/me and answers nothing', () async {
      final (api, sent, _) = service(
        (request) => ResponseBody.fromString('', 204),
      );

      await api.deleteAccount('test-access');

      final request = sent.single;
      expect(request.method, 'DELETE');
      expect(request.uri.path, '/v1/me');
      expect(request.headers['authorization'], 'Bearer test-access');
    });

    test('quota entries ask one page and read the ledger', () async {
      final (api, sent, _) = service(
        agreed(
          (request) => request.uri.path == '/v1/quota/entries'
              ? jsonBody({
                  'entries': [
                    {
                      'id': 2,
                      'delta_seconds': -30,
                      'balance_after_seconds': 270,
                      'kind': 'settle',
                      'call_id': 'srv-call-1',
                      'reason': null,
                      'created_at': '2026-01-01T12:05:00Z',
                    },
                    {
                      'id': 1,
                      'delta_seconds': 600,
                      'balance_after_seconds': 600,
                      'kind': 'grant',
                      'call_id': null,
                      'reason': 'invitation',
                      'created_at': '2026-01-01T11:00:00Z',
                    },
                  ],
                  'next_cursor': '2026-01-01T11:00:00Z',
                })
              : throw StateError('unexpected'),
        ),
      );

      final page = await api.quotaEntries('test-access');

      final request = sent.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/v1/quota/entries');
      expect(request.uri.queryParameters['limit'], '20');
      expect(request.uri.queryParameters.containsKey('before'), isFalse);
      expect(page.entries, hasLength(2));
      expect(page.entries.first.id, 2);
      expect(page.entries.first.kind, 'settle');
      expect(page.entries.first.callId, 'srv-call-1');
      expect(page.entries.last.kind, 'grant');
      expect(page.entries.last.reason, 'invitation');
      expect(page.nextCursor, '2026-01-01T11:00:00Z');
    });

    test('an older page asks with the cursor it was handed', () async {
      final (api, sent, _) = service(
        agreed(
          (request) => request.uri.path == '/v1/quota/entries'
              ? jsonBody({'entries': <Object?>[], 'next_cursor': null})
              : throw StateError('unexpected'),
        ),
      );

      final page = await api.quotaEntries(
        'test-access',
        before: '2026-01-01T11:00:00Z',
        limit: 5,
      );

      expect(sent.single.uri.queryParameters['before'], '2026-01-01T11:00:00Z');
      expect(sent.single.uri.queryParameters['limit'], '5');
      expect(page.entries, isEmpty);
      expect(page.nextCursor, isNull);
    });

    test(
      'a ledger kind this build does not know is a protocol failure',
      () async {
        final (api, _, _) = service(
          agreed(
            (request) => request.uri.path == '/v1/quota/entries'
                ? jsonBody({
                    'entries': [
                      {
                        'id': 1,
                        'delta_seconds': 10,
                        'balance_after_seconds': 10,
                        'kind': 'mystery',
                        'call_id': null,
                        'reason': null,
                        'created_at': '2026-01-01T11:00:00Z',
                      },
                    ],
                    'next_cursor': null,
                  })
                : throw StateError('unexpected'),
          ),
        );

        final failure = await failureOf(api.quotaEntries('test-access'));
        expect(failure?.code, 'protocol');
      },
    );
  });
}
