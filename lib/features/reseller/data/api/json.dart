typedef Json = Map<String, dynamic>;

/// Tolerant reads of an API answer: a missing or unexpected field gives an empty
/// value, never a crash (the site can evolve before the app does).
extension JsonRead on Json {
  String str(String key, [String fallback = '']) => strOrNull(key) ?? fallback;

  /// `null` for a missing, non-text or blank value.
  String? strOrNull(String key) {
    final v = this[key];
    return v is String && v.trim().isNotEmpty ? v : null;
  }

  /// Amounts arrive as integers or decimals depending on the value.
  double number(String key) => numberOrNull(key) ?? 0;

  double? numberOrNull(String key) {
    final v = this[key];
    return v is num && v.isFinite ? v.toDouble() : null;
  }

  int integer(String key, [int fallback = 0]) =>
      numberOrNull(key)?.round() ?? fallback;

  bool flag(String key) => this[key] == true;

  DateTime? date(String key) {
    final v = this[key];
    return v is String ? DateTime.tryParse(v) : null;
  }

  Json? objOrNull(String key) {
    final v = this[key];
    return v is Map ? v.cast<String, dynamic>() : null;
  }

  Json obj(String key) => objOrNull(key) ?? const {};

  List<T> list<T>(String key, T Function(Json item) read) {
    final v = this[key];
    return [
      if (v is List)
        for (final item in v)
          if (item is Map) read(item.cast<String, dynamic>()),
    ];
  }

  List<String> strings(String key) {
    final v = this[key];
    return [
      if (v is List)
        for (final item in v)
          if (item is String) item,
    ];
  }
}
