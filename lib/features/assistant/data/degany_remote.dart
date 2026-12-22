import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/services/atomic_file.dart';
import '../domain/llm_provider.dart';
import 'degany_env.dart';

/// Degany's settings as published by the website that relays its requests
/// (`/api/degany/config`, set in influencor-web's `.env`). Changing them there
/// changes every installed app, without a new build. Holds no key: the relay
/// keeps the provider's.
@immutable
class DeganyRemote {
  const DeganyRemote({
    required this.ready,
    required this.userModels,
    this.provider,
    this.model = '',
  });

  /// The relay has everything it needs to answer.
  final bool ready;

  /// Users may choose their own provider, key and model.
  final bool userModels;

  /// Null when unknown to this version of the app.
  final LlmProviderKind? provider;

  /// Empty = the provider's default model.
  final String model;

  /// Null when [json] is not a usable answer (error page, older server…).
  static DeganyRemote? parse(Object? json) {
    if (json is! Map) return null;
    final ready = json['ready'];
    final userModels = json['userModels'];
    if (ready is! bool || userModels is! bool) return null;
    final provider = json['provider'];
    final model = json['model'];
    return DeganyRemote(
      ready: ready,
      userModels: userModels,
      provider: provider is String ? DeganyEnv.providerNamed(provider) : null,
      model: model is String ? model.trim() : '',
    );
  }
}

/// Downloads [DeganyRemote] and keeps the last answer for offline launches.
class DeganyRemoteService {
  DeganyRemoteService({
    http.Client? client,
    Future<File> Function()? file,
    this.timeout = const Duration(seconds: 6),
  })  : _client = client ?? http.Client(),
        _fileOverride = file;

  final http.Client _client;
  final Future<File> Function()? _fileOverride;
  final Duration timeout;

  static const _fileName = 'degany_remote.json';

  Future<File> _file() async {
    if (_fileOverride case final override?) return override();
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, _fileName));
  }

  /// The last settings received, or null.
  Future<DeganyRemote?> cached() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      return DeganyRemote.parse(jsonDecode(await file.readAsString()));
    } catch (_) {
      return null;
    }
  }

  /// The current settings, or null when the site cannot be read.
  Future<DeganyRemote?> fetch(Uri uri) async {
    try {
      final res = await _client.get(uri,
          headers: const {'Cache-Control': 'no-cache'}).timeout(timeout);
      if (res.statusCode != 200) return null;
      final body = utf8.decode(res.bodyBytes);
      final remote = DeganyRemote.parse(jsonDecode(body));
      if (remote == null) return null;
      try {
        await writeStringAtomic(await _file(), body);
      } catch (_) {
        // Not cached: the settings still apply to this session.
      }
      return remote;
    } catch (_) {
      return null;
    }
  }
}
