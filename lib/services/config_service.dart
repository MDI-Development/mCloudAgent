import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/mapper_config.dart';
import 'win32_bridge.dart';

class ConfigService {
  ConfigService(this._win32);

  static const String _prefsKey = 'mcloud_agent_config_v1';
  final Win32Bridge _win32;
  List<String> _appliedPolicies = const [];

  List<String> get appliedPolicies => _appliedPolicies;

  Future<MapperConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    MapperConfig config;
    if (raw != null && raw.isNotEmpty) {
      try {
        config = MapperConfig.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        config = const MapperConfig();
      }
    } else {
      config = const MapperConfig();
    }

    // Apply enterprise Intune/GPO registry overrides if present
    final policyResult = _win32.readEnterprisePolicyOverrides();
    _appliedPolicies = policyResult.descriptions;
    if (policyResult.overrides.isNotEmpty) {
      final merged = Map<String, dynamic>.from(config.toJson());
      for (final entry in policyResult.overrides.entries) {
        final key = entry.key == 'O365CustomerName' ? 'tenantName' : entry.key;
        final val = entry.value;
        if (merged.containsKey(key)) {
          final existing = merged[key];
          if (existing is bool && val is int) {
            merged[key] = val != 0;
          } else if (existing is int && val is int) {
            merged[key] = val;
          } else {
            merged[key] = val;
          }
        }
      }
      config = MapperConfig.fromJson(merged);
    }

    final startupActual = _win32.isRunAtStartupEnabled();
    if (startupActual != config.startWithWindows) {
      config = config.copyWith(startWithWindows: startupActual);
    }

    return config;
  }

  Future<void> save(MapperConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(config.toJson()));
    _win32.setRunAtStartup(
      config.startWithWindows,
      minimized: config.startMinimizedToTray,
    );
  }
}
