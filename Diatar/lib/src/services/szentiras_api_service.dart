import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class SzentirasTranslation {
  const SzentirasTranslation({
    required this.abbrev,
    required this.name,
    this.language = '',
  });

  final String abbrev;
  final String name;
  final String language;

  factory SzentirasTranslation.fromJson(Map<String, dynamic> json) {
    return SzentirasTranslation(
      abbrev: json['abbrev'] as String? ?? '',
      name: json['name'] as String? ?? '',
      language: json['language'] as String? ?? '',
    );
  }
}

class SzentirasVerse {
  const SzentirasVerse({required this.reference, required this.text});

  final String reference;
  final String text;
}

class SzentirasQuoteResult {
  const SzentirasQuoteResult({
    required this.translationName,
    required this.translationAbbrev,
    required this.verses,
  });

  final String translationName;
  final String translationAbbrev;
  final List<SzentirasVerse> verses;
}

enum SzentirasApiErrorKind {
  emptyKey,
  invalidKey,
  disabledKey,
  rateLimited,
  httpError,
  invalidResponse,
  timeout,
  network,
}

class SzentirasApiService {
  SzentirasApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  static const String _baseUrl = 'https://szentiras.eu/api';

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  Map<String, String> _headers(String apiKey) => <String, String>{
    'X-API-Key': apiKey,
  };

  /// Checks the API key against `/api/forditasok` without side effects.
  /// Throws [SzentirasApiException] when the request or key is rejected.
  Future<void> testApiKey(String apiKey) async {
    await getTranslations(apiKey);
  }

  Future<List<SzentirasTranslation>> getTranslations(String apiKey) async {
    final String trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const SzentirasApiException(SzentirasApiErrorKind.emptyKey);
    }
    final http.Response response = await _get(
      Uri.parse('$_baseUrl/forditasok'),
      trimmedKey,
    );
    _throwForErrorStatus(response.statusCode);
    final Map<String, dynamic> decoded = _decodeJsonObject(response.body);
    final dynamic rawTranslations = decoded['translations'];
    if (rawTranslations is! List<dynamic>) {
      throw const SzentirasApiException(SzentirasApiErrorKind.invalidResponse);
    }
    final List<SzentirasTranslation> translations = <SzentirasTranslation>[];
    for (final dynamic entry in rawTranslations) {
      if (entry is! Map<String, dynamic>) {
        throw const SzentirasApiException(
          SzentirasApiErrorKind.invalidResponse,
        );
      }
      translations.add(SzentirasTranslation.fromJson(entry));
    }
    return translations;
  }

  Future<SzentirasQuoteResult> getQuote(
    String apiKey,
    String reference, {
    String? translation,
  }) async {
    final String trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const SzentirasApiException(SzentirasApiErrorKind.emptyKey);
    }
    final String path = translation != null && translation.isNotEmpty
        ? '$_baseUrl/idezet/$reference/$translation'
        : '$_baseUrl/idezet/$reference';
    final Uri uri = Uri.parse(path);
    final http.Response response = await _get(uri, trimmedKey);
    _throwForErrorStatus(response.statusCode);
    final Map<String, dynamic> decoded = _decodeJsonObject(response.body);
    final dynamic rawValasz = decoded['valasz'];
    final Map<String, dynamic> valasz = rawValasz is Map<String, dynamic>
        ? rawValasz
        : <String, dynamic>{};
    final dynamic rawForditas = valasz['forditas'];
    final Map<String, dynamic> forditasInfo =
        rawForditas is Map<String, dynamic> ? rawForditas : <String, dynamic>{};
    final String translationName = forditasInfo['nev'] as String? ?? '';
    final String translationAbbrev = forditasInfo['rov'] as String? ?? '';
    final dynamic rawVerses = valasz['versek'];
    final List<dynamic> versesList = rawVerses is List<dynamic>
        ? rawVerses
        : <dynamic>[];
    final List<SzentirasVerse> verses = <SzentirasVerse>[];
    for (final dynamic entry in versesList) {
      if (entry is! Map<String, dynamic>) {
        throw const SzentirasApiException(
          SzentirasApiErrorKind.invalidResponse,
        );
      }
      final dynamic rawHely = entry['hely'];
      final Map<String, dynamic> hely = rawHely is Map<String, dynamic>
          ? rawHely
          : <String, dynamic>{};
      verses.add(
        SzentirasVerse(
          reference: hely['szep'] as String? ?? '',
          text: entry['szoveg'] as String? ?? '',
        ),
      );
    }
    return SzentirasQuoteResult(
      translationName: translationName,
      translationAbbrev: translationAbbrev,
      verses: verses,
    );
  }

  Future<http.Response> _get(Uri uri, String apiKey) async {
    try {
      return await _client.get(uri, headers: _headers(apiKey)).timeout(timeout);
    } on TimeoutException {
      throw const SzentirasApiException(SzentirasApiErrorKind.timeout);
    } on http.ClientException {
      throw const SzentirasApiException(SzentirasApiErrorKind.network);
    } on ArgumentError {
      throw const SzentirasApiException(SzentirasApiErrorKind.invalidKey);
    }
  }

  void _throwForErrorStatus(int statusCode) {
    if (statusCode == 401) {
      throw const SzentirasApiException(
        SzentirasApiErrorKind.invalidKey,
        statusCode: 401,
      );
    }
    if (statusCode == 403) {
      throw const SzentirasApiException(
        SzentirasApiErrorKind.disabledKey,
        statusCode: 403,
      );
    }
    if (statusCode == 429) {
      throw const SzentirasApiException(
        SzentirasApiErrorKind.rateLimited,
        statusCode: 429,
      );
    }
    if (statusCode < 200 || statusCode >= 300) {
      throw SzentirasApiException(
        SzentirasApiErrorKind.httpError,
        statusCode: statusCode,
      );
    }
  }

  Map<String, dynamic> _decodeJsonObject(String body) {
    try {
      final dynamic decoded = json.decode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      // Fall through to the typed exception below.
    }
    throw const SzentirasApiException(SzentirasApiErrorKind.invalidResponse);
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class SzentirasApiException implements Exception {
  const SzentirasApiException(this.kind, {this.statusCode});

  final SzentirasApiErrorKind kind;
  final int? statusCode;

  @override
  String toString() {
    return 'SzentirasApiException(${kind.name}, statusCode: $statusCode)';
  }
}
