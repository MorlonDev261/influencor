import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api/json.dart';

class SpaceUser {
  const SpaceUser({required this.id, this.name, this.email, this.image});

  factory SpaceUser.fromJson(Json j) => SpaceUser(
        id: j.str('id'),
        name: j.strOrNull('name'),
        email: j.strOrNull('email'),
        image: j.strOrNull('image'),
      );

  final String id;
  final String? name;
  final String? email;
  final String? image;

  Json toJson() => {'id': id, 'name': name, 'email': email, 'image': image};
}

class SpaceSession {
  const SpaceSession({required this.token, required this.user});

  final String token;
  final SpaceUser user;
}

/// Keeps the reseller session in the platform's secure storage (Keystore,
/// Keychain, DPAPI) and nowhere else: not in the settings file, not in a log.
class SessionStore {
  const SessionStore();

  static const _storage = FlutterSecureStorage(
    // Values written by an older algorithm are migrated, never lost.
    aOptions: AndroidOptions(migrateOnAlgorithmChange: true),
  );
  static const _key = 'reseller_session';

  Future<SpaceSession?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      final v = jsonDecode(raw);
      if (v is! Map) return null;
      final json = v.cast<String, dynamic>();
      final token = json.strOrNull('token');
      final user = SpaceUser.fromJson(json.obj('user'));
      if (token == null || user.id.isEmpty) return null;
      return SpaceSession(token: token, user: user);
    } catch (e) {
      // Keystore reset (backup restored on another phone…): signing in again is
      // the only way out, a crash at start-up would not help.
      debugPrint('Reseller session unreadable: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> write(SpaceSession session) => _storage.write(
        key: _key,
        value:
            jsonEncode({'token': session.token, 'user': session.user.toJson()}),
      );

  Future<void> clear() => _storage.delete(key: _key);
}
