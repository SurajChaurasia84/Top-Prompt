import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UpdateService {
  static const String _lastCheckKey = 'last_in_app_update_check_ms';
  static const Duration _cooldown = Duration(hours: 24);
  static bool _checkedThisSession = false;

  /// Checks Google Play Store for an available flexible update at most once every 24 hours.
  /// Silently ignores errors on debug/sideloaded builds where Play Store is unavailable.
  static Future<void> checkForFlexibleUpdate() async {
    if (_checkedThisSession || kIsWeb || !Platform.isAndroid) return;
    _checkedThisSession = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final lastCheckMs = prefs.getInt(_lastCheckKey) ?? 0;
      if (nowMs - lastCheckMs < _cooldown.inMilliseconds) {
        return;
      }

      await prefs.setInt(_lastCheckKey, nowMs);

      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          await InAppUpdate.completeFlexibleUpdate();
        }
      }
    } catch (_) {}
  }
}
