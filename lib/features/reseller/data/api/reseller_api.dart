import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../reseller_config.dart';
import 'json.dart';

/// A refused or failed call. The [message] is ready to show (the API answers in
/// French); decisions are taken on [code] and [status], never on the text.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.status = 0,
    this.code,
    this.suggestions = const [],
  });

  /// No answer from the server: no network, or too slow.
  const ApiException.offline()
      : this('Connexion impossible. Vérifiez votre réseau, puis réessayez.',
            code: 'OFFLINE');

  /// HTTP status, `0` when the server did not answer.
  final int status;
  final String? code;
  final String message;

  /// Free usernames offered when the chosen one is taken.
  final List<String> suggestions;

  bool get isOffline => code == 'OFFLINE';
  bool get isNotFound => status == 404;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// « These data changed »: never their content. The [cursor] is given back when
/// reconnecting, so that nothing is missed.
typedef ServerSignal = ({List<String> topics, String? cursor});

/// HTTP client of the reseller space. The session token travels only in the
/// `Authorization` header: never in a URL, a log or an error.
class ResellerApi {
  ResellerApi({
    required this.readToken,
    this.onSessionEnded,
    http.Client? client,
    Uri? base,
  })  : _client = client ?? http.Client(),
        base = base ?? defaultBase;

  /// `--dart-define=INFLUENCOR_API_URL=http://localhost:4400` targets a local
  /// server, in debug only: a released app always speaks HTTPS to the real site.
  static const _override = String.fromEnvironment('INFLUENCOR_API_URL');

  static final Uri defaultBase = resolveBase(_override, debug: kDebugMode);

  @visibleForTesting
  static Uri resolveBase(String override, {required bool debug}) {
    final site = Uri.https(ResellerConfig.mainHost);
    if (override.isEmpty) return site;
    final uri = Uri.tryParse(override);
    if (uri == null || uri.host.isEmpty) return site;
    return uri.isScheme('https') || (debug && uri.isScheme('http'))
        ? uri
        : site;
  }

  static const timeout = Duration(seconds: 20);

  final Uri base;
  final http.Client _client;

  /// Current session token, or `null` when signed out.
  final String? Function() readToken;

  /// Called when the server refuses the token that was sent.
  final void Function(String token)? onSessionEnded;

  void close() => _client.close();

  Uri url(String path, [Map<String, String?> query = const {}]) {
    final cleaned = {
      for (final e in query.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    return base.replace(
        path: path, queryParameters: cleaned.isEmpty ? null : cleaned);
  }

  Future<Json> get(String path, [Map<String, String?> query = const {}]) =>
      getUri(url(path, query));

  Future<Json> getUri(Uri uri) => _json('GET', uri);

  Future<Json> post(String path, [Json body = const {}]) =>
      _json('POST', url(path), body);

  Future<Json> patch(String path, Json body) => _json('PATCH', url(path), body);

  Future<Json> put(String path, Json body) => _json('PUT', url(path), body);

  Future<Json> delete(String path,
          {Json? body, Map<String, String?> query = const {}}) =>
      _json('DELETE', url(path, query), body);

  /// A file served by the API (CSV export).
  Future<Uint8List> download(String path) async {
    final token = readToken();
    final response = await _send('GET', url(path), token: token);
    if (response.statusCode != 200) throw _error(response, token);
    return response.bodyBytes;
  }

  /// Sends raw bytes to a signed storage URL and returns its `ETag`. No token:
  /// it is another host.
  Future<String> upload(Uri target, Uint8List bytes, String contentType) async {
    final response = await _guard(() => _client
        .put(target, headers: {'Content-Type': contentType}, body: bytes)
        .timeout(const Duration(minutes: 5)));
    if (response.statusCode ~/ 100 != 2) {
      throw ApiException("L'image n'a pas pu être envoyée. Réessayez.",
          status: response.statusCode);
    }
    return response.headers['etag'] ?? '';
  }

  /// Changes announced by the server as they happen (Server-Sent Events). The
  /// stream ends or fails when the connection drops: the caller reconnects.
  /// Cancelling it closes the connection at once.
  Future<Stream<ServerSignal>> signals({String? after}) async {
    final token = readToken();
    final request = http.Request('GET', url('/api/realtime'))
      ..followRedirects = false
      ..headers['Accept'] = 'text/event-stream';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (after != null) request.headers['Last-Event-ID'] = after;
    final response = await _client.send(request).timeout(timeout);
    if (response.statusCode != 200) {
      throw _error(await http.Response.fromStream(response), token);
    }
    String? cursor;
    var data = '';
    return response.stream
        // The server speaks every 25 s: a longer silence is a dead connection.
        .timeout(const Duration(seconds: 60))
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .expand((line) {
      if (line.startsWith('id:')) {
        cursor = line.substring(3).trim();
      } else if (line.startsWith('data:')) {
        data += line.substring(5).trim();
      } else if (line.isEmpty) {
        final signal = (topics: _topics(data), cursor: cursor);
        data = '';
        return [signal];
      }
      return const [];
    });
  }

  static List<String> _topics(String data) {
    if (data.isEmpty) return const [];
    try {
      final v = jsonDecode(data);
      return v is Map ? v.cast<String, dynamic>().strings('topics') : const [];
    } on FormatException {
      return const [];
    }
  }

  Future<Json> _json(String method, Uri uri, [Json? body]) async {
    final token = readToken();
    final response = await _send(method, uri, token: token, body: body);
    if (response.statusCode ~/ 100 != 2) throw _error(response, token);
    final decoded = _decode(response);
    if (decoded == null) {
      throw ApiException('Réponse inattendue du serveur. Réessayez.',
          status: response.statusCode, code: 'BAD_RESPONSE');
    }
    return decoded;
  }

  Future<http.Response> _send(String method, Uri uri,
      {String? token, Json? body}) {
    final request = http.Request(method, uri)
      // The API never redirects: following one could carry the token elsewhere.
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _guard(() =>
        _client.send(request).then(http.Response.fromStream).timeout(timeout));
  }

  Future<http.Response> _guard(Future<http.Response> Function() call) async {
    try {
      return await call();
    } on TimeoutException {
      throw const ApiException.offline();
    } on http.ClientException {
      throw const ApiException.offline();
    } catch (e) {
      // Socket and TLS failures are platform types (dart:io) that the web build
      // does not know: anything thrown before an answer means « no network ».
      if (e is Error) rethrow;
      throw const ApiException.offline();
    }
  }

  static Json? _decode(http.Response response) {
    try {
      final v = jsonDecode(utf8.decode(response.bodyBytes));
      return v is Map ? v.cast<String, dynamic>() : null;
    } on FormatException {
      return null;
    }
  }

  ApiException _error(http.Response response, String? token) {
    final json = _decode(response) ?? const {};
    final status = response.statusCode;
    if (status == 401 && token != null) onSessionEnded?.call(token);
    return ApiException(
      json.strOrNull('error') ??
          (status >= 500
              ? 'Le serveur ne répond pas pour le moment. Réessayez plus tard.'
              : 'Action impossible pour le moment. Réessayez.'),
      status: status,
      code: json.strOrNull('code'),
      suggestions: json.strings('suggestions'),
    );
  }

  /// Address of a picture, resized by the site (`/_next/image`): lighter, and
  /// always in a format the phone can decode. SVG files are served as they are.
  Uri imageUrl(String source, int width) {
    if (_isSvg(source)) return base.resolve(source);
    return url('/_next/image',
        {'url': source, 'w': '${_allowedWidth(width)}', 'q': '75'});
  }

  static bool _isSvg(String source) =>
      (Uri.tryParse(source)?.path ?? source).toLowerCase().endsWith('.svg');

  /// Next.js only serves its configured widths.
  static const _widths = [64, 96, 128, 256, 384, 640, 828, 1080, 1200, 1920];

  static int _allowedWidth(int width) =>
      _widths.firstWhere((w) => w >= width, orElse: () => _widths.last);
}
