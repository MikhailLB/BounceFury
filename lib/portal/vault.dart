import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/launch_mode.dart';

/// Secure and standard persistence store for app configuration and user preferences.
class Vault {
  static const _kLaunchMode = 'bf_launch_mode';
  static const _kSavedTarget = 'bf_st';
  static const _kTargetExpiry = 'bf_target_expiry';
  static const _kPromptCooldownUntil = 'bf_prompt_cooldown_until';
  static const _kPushGranted = 'bf_push_granted';
  static const _kPushOsDenied = 'bf_push_os_denied';
  static const _kPendingPushTarget = 'bf_pp';

  final FlutterSecureStorage _safe = const FlutterSecureStorage();
  late SharedPreferences _prefs;

  Future<void> open() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ─── Launch mode ─────────────────────────────────────────

  LaunchMode get launchMode => LaunchMode.parse(_prefs.getString(_kLaunchMode));

  Future<void> setLaunchMode(LaunchMode mode) =>
      _prefs.setString(_kLaunchMode, mode.encode());

  // ─── Saved content target ────────────────────────────────

  Future<String?> readSavedTarget() => _safe.read(key: _kSavedTarget);

  Future<void> writeSavedTarget(String url) =>
      _safe.write(key: _kSavedTarget, value: url);

  int? get targetExpiresAt => _prefs.getInt(_kTargetExpiry);

  Future<void> setTargetExpiresAt(int seconds) =>
      _prefs.setInt(_kTargetExpiry, seconds);

  bool get isTargetExpired {
    final expiry = targetExpiresAt;
    if (expiry == null) return true;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= expiry;
  }

  // ─── Push permission gating ──────────────────────────────

  bool get pushGranted => _prefs.getBool(_kPushGranted) ?? false;

  Future<void> setPushGranted(bool granted) =>
      _prefs.setBool(_kPushGranted, granted);

  /// True once user has declined push permission in OS dialog.
  bool get pushOsDenied => _prefs.getBool(_kPushOsDenied) ?? false;

  Future<void> markPushOsDenied() => _prefs.setBool(_kPushOsDenied, true);

  int? get promptCooldownUntil => _prefs.getInt(_kPromptCooldownUntil);

  Future<void> setPromptCooldownUntil(int seconds) =>
      _prefs.setInt(_kPromptCooldownUntil, seconds);

  bool shouldShowPushPrompt() {
    if (pushGranted) return false;
    if (pushOsDenied) return false;
    final cooldown = promptCooldownUntil;
    if (cooldown == null) return true;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= cooldown;
  }

  // ─── Pending push URL (one-shot, cold start only) ────────

  Future<String?> readPendingPushTarget() =>
      _safe.read(key: _kPendingPushTarget);

  Future<void> writePendingPushTarget(String? url) async {
    if (url == null) {
      await _safe.delete(key: _kPendingPushTarget);
    } else {
      await _safe.write(key: _kPendingPushTarget, value: url);
    }
  }

  /// Reads and clears in one atomic step.
  Future<String?> takePendingPushTarget() async {
    final value = await readPendingPushTarget();
    if (value != null) {
      await _safe.delete(key: _kPendingPushTarget);
    }
    return value;
  }
}
