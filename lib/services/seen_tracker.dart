import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Tracks per-item "last seen" timestamps to show "Updated" badges.
// When updatedAt > lastSeen, the item has unseen changes.

class SeenTracker {
  static const _prefix = 'seen_';
  static final Map<String, ValueNotifier<bool>> _notifiers = {};

  static ValueNotifier<bool> isSeen(String id, dynamic updatedAt) {
    if (!_notifiers.containsKey(id)) {
      _notifiers[id] = ValueNotifier<bool>(true);
      _checkSeenState(id, updatedAt);
    } else {
      // Re-check in case updatedAt changed
      _checkSeenState(id, updatedAt);
    }
    return _notifiers[id]!;
  }

  static Future<void> _checkSeenState(String id, dynamic updatedAt) async {
    if (id.isEmpty || updatedAt == null) return;
    final prefs = await SharedPreferences.getInstance();
    final lastSeen = prefs.getString('$_prefix$id');
    
    bool seen = true;
    if (lastSeen == null) {
      seen = false;
    } else {
      try {
        final seenDt = DateTime.parse(lastSeen);
        final updateDt = DateTime.parse(updatedAt.toString());
        seen = !updateDt.isAfter(seenDt);
      } catch (_) {
        seen = true;
      }
    }
    
    if (_notifiers.containsKey(id)) {
      _notifiers[id]!.value = seen;
    }
  }

  static Future<bool> hasUpdate(String id, dynamic updatedAt) async {
    if (id.isEmpty || updatedAt == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final lastSeen = prefs.getString('$_prefix$id');
    if (lastSeen == null) return true; // never seen → show badge
    try {
      final seenDt = DateTime.parse(lastSeen);
      final updateDt = DateTime.parse(updatedAt.toString());
      return updateDt.isAfter(seenDt);
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen(String id, dynamic updatedAt) async {
    if (id.isEmpty || updatedAt == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$id', updatedAt.toString());
    if (_notifiers.containsKey(id)) {
      _notifiers[id]!.value = true;
    }
  }
}
