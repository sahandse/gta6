import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LibraryStore extends ChangeNotifier {
  LibraryStore(this.preferences);
  final SharedPreferences preferences;
  Map<String, dynamic> _state = {
    'version': 1,
    'favorites': <String>[],
    'completed': <String>[],
    'notes': <String, dynamic>{},
    'dark': true,
    'spoilers': false,
    'speculative': false,
  };
  String? error;
  bool get dark => _state['dark'] as bool;
  bool get spoilers => _state['spoilers'] as bool;
  bool get speculative => _state['speculative'] as bool;
  Set<String> get favorites =>
      (_state['favorites'] as List).cast<String>().toSet();
  Set<String> get completed =>
      (_state['completed'] as List).cast<String>().toSet();
  String note(String id) => (_state['notes'] as Map)[id] as String? ?? '';
  Future<void> load() async {
    final saved = preferences.getString('library.v1');
    if (saved != null) {
      try {
        _state = validate(saved);
      } on FormatException {
        error = 'فایل ذخیره‌شده قابل خواندن نیست؛ نسخهٔ قبلی حفظ شده است.';
      }
    }
    notifyListeners();
  }

  static Map<String, dynamic> validate(String raw) {
    if (raw.length > 2 * 1024 * 1024) {
      throw const FormatException('Backup too large');
    }
    final dynamic decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Invalid backup');
    }
    for (final key in ['favorites', 'completed']) {
      if (decoded[key] is! List ||
          !(decoded[key] as List).every(
            (dynamic e) => e is String && e.length < 300,
          )) {
        throw const FormatException('Invalid IDs');
      }
    }
    for (final key in ['dark', 'spoilers', 'speculative']) {
      if (decoded[key] is! bool) throw const FormatException('Invalid setting');
    }
    if (decoded['notes'] is! Map ||
        !(decoded['notes'] as Map).entries.every(
          (e) =>
              e.key is String &&
              e.value is String &&
              (e.value as String).length <= 10000,
        )) {
      throw const FormatException('Invalid notes');
    }
    return Map<String, dynamic>.from(decoded);
  }

  String export() => const JsonEncoder.withIndent('  ').convert(_state);
  Future<void> _write(Map<String, dynamic> next) async {
    final result = await preferences.setString('library.v1', jsonEncode(next));
    if (!result) throw StateError('ذخیره انجام نشد');
    _state = next;
    error = null;
    notifyListeners();
  }

  // Queue writes to prevent rapid edits from overwriting one another.
  Future<void> _pending = Future<void>.value();
  Future<void> _queue(Map<String, dynamic> Function() change) {
    final work = _pending.then((_) => _write(change()));
    _pending = work.catchError((Object e) {
      error = 'ذخیره انجام نشد؛ دوباره تلاش کنید.';
      notifyListeners();
    });
    return work;
  }

  Future<void> toggle(String key, String id) => _queue(() {
    final values = (_state[key] as List).cast<String>().toSet();
    if (!values.add(id)) values.remove(id);
    return {..._state, key: values.toList()};
  });
  Future<void> setting(String key, bool value) =>
      _queue(() => {..._state, key: value});
  Future<void> saveNote(String id, String text) => _queue(
    () => {
      ..._state,
      'notes': {...(_state['notes'] as Map), id: text},
    },
  );
  Future<void> restore(String raw) {
    final next = validate(raw);
    return _queue(() => next);
  }
}
