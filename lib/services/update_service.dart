import 'dart:convert';
import 'dart:io';

import '../models/mapper_config.dart';
import 'log_service.dart';
import 'win32_bridge.dart';

class AvailableUpdate {
  const AvailableUpdate({
    required this.version,
    required this.tagName,
    required this.assetName,
    required this.downloadUrl,
    required this.releaseUrl,
  });

  final String version;
  final String tagName;
  final String assetName;
  final String downloadUrl;
  final String releaseUrl;
}

class UpdateService {
  UpdateService(this._log, this._win32);

  final LogService _log;
  final Win32Bridge _win32;

  static String normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx >= 0) v = v.substring(0, plusIdx);
    final dashIdx = v.indexOf('-');
    if (dashIdx >= 0) v = v.substring(0, dashIdx);
    return v.trim();
  }

  static bool isNewerVersion(String candidate, String current) {
    final cParts = _parseParts(normalizeVersion(candidate));
    final curParts = _parseParts(normalizeVersion(current));
    final len = cParts.length > curParts.length ? cParts.length : curParts.length;
    for (var i = 0; i < len; i++) {
      final a = i < cParts.length ? cParts[i] : 0;
      final b = i < curParts.length ? curParts[i] : 0;
      if (a > b) return true;
      if (a < b) return false;
    }
    return false;
  }

  static List<int> _parseParts(String clean) {
    if (clean.isEmpty) return const [0];
    return clean
        .split('.')
        .map((s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
  }

  Future<AvailableUpdate?> checkForUpdate(MapperConfig config) async {
    final repo = config.normalizedGithubRepo;
    if (!repo.contains('/')) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('https://api.github.com/repos/$repo/releases/latest');
      final req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.userAgentHeader, 'mCloudAgent/${MapperConfig.appVersion}');
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');

      final resp = await req.close().timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        await resp.drain<void>();
        _log.warning('GitHub update check returned HTTP ${resp.statusCode}');
        return null;
      }

      final body = await utf8.decoder.bind(resp).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final tagName = (json['tag_name'] as String?) ?? '';
      final version = normalizeVersion(tagName);
      if (!isNewerVersion(version, MapperConfig.appVersion)) {
        return null;
      }

      final assets = (json['assets'] as List<dynamic>?) ?? const [];
      String? chosenName;
      String? chosenUrl;

      for (final item in assets) {
        final m = Map<String, dynamic>.from(item as Map);
        final name = (m['name'] as String?) ?? '';
        final url = (m['browser_download_url'] as String?) ?? '';
        if (name.toLowerCase().endsWith('.zip') && url.isNotEmpty) {
          chosenName = name;
          chosenUrl = url;
          if (name.toLowerCase().contains('win') ||
              name.toLowerCase().contains('x64') ||
              name.toLowerCase().contains('mcloud')) {
            break;
          }
        }
      }

      if (chosenUrl == null) {
        for (final item in assets) {
          final m = Map<String, dynamic>.from(item as Map);
          final name = (m['name'] as String?) ?? '';
          final url = (m['browser_download_url'] as String?) ?? '';
          if (name.toLowerCase().endsWith('.exe') && url.isNotEmpty) {
            chosenName = name;
            chosenUrl = url;
            break;
          }
        }
      }

      if (chosenUrl == null || chosenName == null) {
        _log.warning('Release $tagName found, but no .zip or .exe asset attached');
        return null;
      }

      return AvailableUpdate(
        version: version,
        tagName: tagName,
        assetName: chosenName,
        downloadUrl: chosenUrl,
        releaseUrl: (json['html_url'] as String?) ?? '',
      );
    } catch (e) {
      _log.warning('GitHub update check failed: $e');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  String? findUpdaterExecutable() {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = [
      '$exeDir${Platform.pathSeparator}mCloudUpdater.exe',
      '${Directory.current.path}${Platform.pathSeparator}windows${Platform.pathSeparator}runner${Platform.pathSeparator}resources${Platform.pathSeparator}mCloudUpdater.exe',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  /// Stages a copy of `mCloudUpdater.exe` into `%LOCALAPPDATA%\mCloudAgent\updater_staging`
  /// so it can overwrite all installation files (including itself), then launches it detached.
  bool launchStandaloneUpdater({
    required MapperConfig config,
    required bool launchMinimized,
  }) {
    final updaterSrc = findUpdaterExecutable();
    if (updaterSrc == null) {
      _log.error('mCloudUpdater.exe was not found alongside mCloudAgent.exe');
      return false;
    }

    final repo = config.normalizedGithubRepo;
    if (!repo.contains('/')) {
      _log.error('Cannot launch updater: GitHub repository is not configured');
      return false;
    }

    final localAppData = Platform.environment['LOCALAPPDATA'] ??
        Directory.systemTemp.path;
    final stagingDir = Directory(
      '$localAppData${Platform.pathSeparator}mCloudAgent${Platform.pathSeparator}updater_staging',
    );
    if (!stagingDir.existsSync()) {
      stagingDir.createSync(recursive: true);
    }

    final stagedUpdater =
        '${stagingDir.path}${Platform.pathSeparator}mCloudUpdater.exe';
    try {
      File(updaterSrc).copySync(stagedUpdater);
    } catch (e) {
      _log.error('Failed to stage mCloudUpdater.exe: $e');
      return false;
    }

    final exeFile = File(Platform.resolvedExecutable);
    final appDir = exeFile.parent.path;
    final appExe =
        exeFile.uri.pathSegments.where((s) => s.isNotEmpty).last;

    final args = [
      '--repo "$repo"',
      '--current-version "${MapperConfig.appVersion}"',
      '--app-dir "$appDir"',
      '--app-exe "$appExe"',
      '--pid "$pid"',
      if (launchMinimized) '--minimized',
    ].join(' ');

    _log.info('Launching standalone updater ($stagedUpdater $args)...');
    return _win32.launchDetachedHidden(stagedUpdater, args);
  }
}
