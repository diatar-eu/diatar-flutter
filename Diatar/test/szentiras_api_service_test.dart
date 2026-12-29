import 'dart:async';
import 'dart:convert';

import 'package:diatar_app/src/services/szentiras_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _validBody =
    '{"translations":[{"abbrev":"SZIT","name":"Szent István Társulati Biblia"}],'
    '"defaultTranslationId":1}';

Future<SzentirasApiException> _captureError(
  Future<void> Function() action,
) async {
  try {
    await action();
  } on SzentirasApiException catch (error) {
    return error;
  }
  fail('Expected SzentirasApiException');
}

void main() {
  test(
    'testApiKey calls /forditasok with the trimmed key in X-API-Key',
    () async {
      http.Request? seenRequest;
      final client = MockClient((http.Request request) async {
        seenRequest = request;
        return http.Response(
          _validBody,
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final service = SzentirasApiService(client: client);
      addTearDown(service.dispose);

      await service.testApiKey('  pasted-key-123 \n');

      expect(seenRequest, isNotNull);
      expect(seenRequest!.method, 'GET');
      expect(
        seenRequest!.url.toString(),
        'https://szentiras.eu/api/forditasok',
      );
      expect(seenRequest!.url.queryParameters, isEmpty);
      expect(seenRequest!.headers['x-api-key'], 'pasted-key-123');
    },
  );

  test('getTranslations parses the translations list', () async {
    final client = MockClient((_) async => http.Response(_validBody, 200));
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);
    addTearDown(service.dispose);

    final translations = await service.getTranslations('key');

    expect(translations, hasLength(1));
    expect(translations.single.abbrev, 'SZIT');
    expect(translations.single.name, 'Szent István Társulati Biblia');
  });

  test('an empty or whitespace-only key never hits the network', () async {
    int calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response(_validBody, 200);
    });
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);
    addTearDown(service.dispose);

    final error = await _captureError(() => service.testApiKey(' \n '));

    expect(error.kind, SzentirasApiErrorKind.emptyKey);
    expect(calls, 0);
  });

  test('a 200 HTML challenge page is not accepted as a working key', () async {
    final client = MockClient(
      (_) async =>
          http.Response('<html><body>Just a moment</body></html>', 200),
    );
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);
    addTearDown(service.dispose);

    final error = await _captureError(() => service.testApiKey('key'));

    expect(error.kind, SzentirasApiErrorKind.invalidResponse);
  });

  test(
    'JSON without a translations list is rejected as invalidResponse',
    () async {
      for (final body in <String>[
        '{}',
        '{"translations":null}',
        '{"translations":{}}',
        '{"translations":[42]}',
        '[1,2,3]',
        'not json',
      ]) {
        final client = MockClient((_) async => http.Response(body, 200));
        final service = SzentirasApiService(client: client);
        final error = await _captureError(() => service.testApiKey('key'));
        expect(
          error.kind,
          SzentirasApiErrorKind.invalidResponse,
          reason: 'body: $body',
        );
        service.dispose();
        client.close();
      }
    },
  );

  test('HTTP error statuses map to typed kinds and status codes', () async {
    final cases = <int, SzentirasApiErrorKind>{
      401: SzentirasApiErrorKind.invalidKey,
      403: SzentirasApiErrorKind.disabledKey,
      429: SzentirasApiErrorKind.rateLimited,
      500: SzentirasApiErrorKind.httpError,
      503: SzentirasApiErrorKind.httpError,
    };
    for (final entry in cases.entries) {
      final client = MockClient(
        (_) async => http.Response('{"error":"rejected"}', entry.key),
      );
      final service = SzentirasApiService(client: client);
      final error = await _captureError(
        () => service.testApiKey('rejected-key'),
      );
      expect(error.kind, entry.value, reason: 'HTTP ${entry.key}');
      expect(error.statusCode, entry.key);
      service.dispose();
      client.close();
    }
  });

  test('timeout maps to the timeout error kind', () async {
    final neverCompletes = Completer<http.Response>();
    final client = MockClient((_) => neverCompletes.future);
    addTearDown(client.close);
    final service = SzentirasApiService(
      client: client,
      timeout: const Duration(milliseconds: 20),
    );
    addTearDown(service.dispose);

    final error = await _captureError(() => service.testApiKey('key'));

    expect(error.kind, SzentirasApiErrorKind.timeout);
  });

  test('network failures map to the network error kind', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('connection refused'),
    );
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);
    addTearDown(service.dispose);

    final error = await _captureError(() => service.testApiKey('key'));

    expect(error.kind, SzentirasApiErrorKind.network);
  });

  test(
    'getQuote still parses Hungarian verses and uses typed errors',
    () async {
      http.Request? seenRequest;
      final client = MockClient((http.Request request) async {
        seenRequest = request;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'valasz': <String, dynamic>{
              'forditas': <String, String>{'nev': 'Károli', 'rov': 'KG'},
              'versek': <Map<String, dynamic>>[
                <String, dynamic>{
                  'hely': <String, String>{'szep': '1Kor 13,4'},
                  'szoveg': 'A szeretet türelmes, a szeretet jóságos.',
                },
              ],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      final service = SzentirasApiService(client: client);
      addTearDown(service.dispose);

      final result = await service.getQuote(
        '  quote-key ',
        '1Kor13,4',
        translation: 'KG',
      );

      expect(
        seenRequest!.url.toString(),
        'https://szentiras.eu/api/idezet/1Kor13,4/KG',
      );
      expect(seenRequest!.headers['x-api-key'], 'quote-key');
      expect(result.translationName, 'Károli');
      expect(result.translationAbbrev, 'KG');
      expect(result.verses.single.reference, '1Kor 13,4');
      expect(
        result.verses.single.text,
        'A szeretet türelmes, a szeretet jóságos.',
      );
    },
  );

  test('getQuote maps 401 and 429 to typed exceptions', () async {
    for (final entry in <int, SzentirasApiErrorKind>{
      401: SzentirasApiErrorKind.invalidKey,
      429: SzentirasApiErrorKind.rateLimited,
    }.entries) {
      final client = MockClient((_) async => http.Response('', entry.key));
      final service = SzentirasApiService(client: client);
      final error = await _captureError(
        () => service.getQuote('bad', 'Jn3,16'),
      );
      expect(error.kind, entry.value);
      service.dispose();
      client.close();
    }
  });
}
