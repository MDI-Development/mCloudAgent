import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

class GitHubReleaseAsset {
  const GitHubReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });

  final String name;
  final String downloadUrl;
  final int size;

  factory GitHubReleaseAsset.fromJson(Map<String, dynamic> json) {
    return GitHubReleaseAsset(
      name: (json['name'] as String?) ?? '',
      downloadUrl: (json['browser_download_url'] as String?) ?? '',
      size: (json['size'] as int?) ?? 0,
    );
  }
}

class GitHubReleaseInfo {
  const GitHubReleaseInfo({
    required this.tagName,
    required this.version,
    required this.name,
    required this.body,
    required this.htmlUrl,
    required this.assets,
  });

  final String tagName;
  final String version;
  final String name;
  final String body;
  final String htmlUrl;
  final List<GitHubReleaseAsset> assets;

  factory GitHubReleaseInfo.fromJson(Map<String, dynamic> json) {
    final rawTag = (json['tag_name'] as String?) ?? '';
    final rawAssets = (json['assets'] as List<dynamic>?) ?? const [];
    return GitHubReleaseInfo(
      tagName: rawTag,
      version: normalizeVersion(rawTag),
      name: (json['name'] as String?) ?? rawTag,
      body: (json['body'] as String?) ?? '',
      htmlUrl: (json['html_url'] as String?) ?? '',
      assets: rawAssets
          .map((e) => GitHubReleaseAsset.fromJson(
              Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

String normalizeVersion(String raw) {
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

/// Returns true if [candidate] represents a strictly newer semver than [current].
bool isNewerVersion(String candidate, String current) {
  final cParts = _parseVersionParts(normalizeVersion(candidate));
  final curParts = _parseVersionParts(normalizeVersion(current));
  final len = cParts.length > curParts.length ? cParts.length : curParts.length;
  for (var i = 0; i < len; i++) {
    final a = i < cParts.length ? cParts[i] : 0;
    final b = i < curParts.length ? curParts[i] : 0;
    if (a > b) return true;
    if (a < b) return false;
  }
  return false;
}

List<int> _parseVersionParts(String clean) {
  if (clean.isEmpty) return const [0];
  return clean
      .split('.')
      .map((s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
}

/// Picks the best Windows release asset (prefers `.zip` bundle, then `.exe`).
GitHubReleaseAsset? selectBestWindowsAsset(List<GitHubReleaseAsset> assets) {
  final zips = assets
      .where((a) =>
          a.name.toLowerCase().endsWith('.zip') && a.downloadUrl.isNotEmpty)
      .toList();
  if (zips.isNotEmpty) {
    final winZip = zips.where((a) {
      final n = a.name.toLowerCase();
      return n.contains('win') || n.contains('x64') || n.contains('mcloud');
    }).toList();
    return winZip.isNotEmpty ? winZip.first : zips.first;
  }

  final exes = assets
      .where((a) =>
          a.name.toLowerCase().endsWith('.exe') && a.downloadUrl.isNotEmpty)
      .toList();
  if (exes.isNotEmpty) return exes.first;
  return null;
}

Future<GitHubReleaseInfo?> fetchLatestGitHubRelease(
  String repoSlug, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final cleanRepo = normalizeRepoSlug(repoSlug);
  if (!cleanRepo.contains('/')) return null;

  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final uri = Uri.parse(
      'https://api.github.com/repos/$cleanRepo/releases/latest',
    );
    final req = await client.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, 'mCloudAgent-Updater/1.0');
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    final resp = await req.close().timeout(timeout);
    if (resp.statusCode != 200) {
      await resp.drain<void>();
      return null;
    }
    final body = await utf8.decoder.bind(resp).join();
    final json = jsonDecode(body) as Map<String, dynamic>;
    return GitHubReleaseInfo.fromJson(json);
  } finally {
    client.close(force: true);
  }
}

String normalizeRepoSlug(String raw) {
  var s = raw.trim();
  s = s.replaceFirst(RegExp(r'^https?://github\.com/', caseSensitive: false), '');
  if (s.endsWith('.git')) s = s.substring(0, s.length - 4);
  if (s.endsWith('/')) s = s.substring(0, s.length - 1);
  final parts = s.split('/').where((p) => p.isNotEmpty).toList();
  if (parts.length >= 2) {
    return '${parts[0]}/${parts[1]}';
  }
  return s;
}

Future<File> downloadAssetToFile(
  String url,
  String destPath, {
  void Function(int received, int total)? onProgress,
}) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await client.getUrl(Uri.parse(url));
    req.headers.set(HttpHeaders.userAgentHeader, 'mCloudAgent-Updater/1.0');
    req.followRedirects = true;
    final resp = await req.close();
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException(
        'Download failed with HTTP ${resp.statusCode}',
        uri: Uri.parse(url),
      );
    }

    final total = resp.contentLength;
    var received = 0;
    final outFile = File(destPath);
    outFile.parent.createSync(recursive: true);
    final sink = outFile.openWrite();
    try {
      await for (final chunk in resp) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
    } finally {
      await sink.close();
    }
    return outFile;
  } finally {
    client.close(force: true);
  }
}

/// Extracts [zipFile] into a staging folder, unwraps a single top-level directory
/// if present (e.g. `Release/` or `mCloudAgent/`), and overlays all files onto [targetDir].
Future<void> extractAndInstallZip({
  required File zipFile,
  required Directory targetDir,
  required Directory stagingDir,
}) async {
  if (stagingDir.existsSync()) {
    stagingDir.deleteSync(recursive: true);
  }
  stagingDir.createSync(recursive: true);

  await extractFileToDisk(zipFile.path, stagingDir.path);

  // Determine source root (unwrap single top-level folder if archive contains one)
  var sourceRoot = stagingDir;
  final topEntries = stagingDir.listSync();
  if (topEntries.length == 1 && topEntries.first is Directory) {
    sourceRoot = topEntries.first as Directory;
  }

  if (!targetDir.existsSync()) {
    targetDir.createSync(recursive: true);
  }

  _copyDirectoryContents(sourceRoot, targetDir);
}

void _copyDirectoryContents(Directory src, Directory dst) {
  for (final entity in src.listSync(followLinks: false)) {
    final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final destPath = '${dst.path}${Platform.pathSeparator}$name';
    if (entity is Directory) {
      final subDst = Directory(destPath);
      if (!subDst.existsSync()) {
        subDst.createSync(recursive: true);
      }
      _copyDirectoryContents(entity, subDst);
    } else if (entity is File) {
      entity.copySync(destPath);
    }
  }
}
