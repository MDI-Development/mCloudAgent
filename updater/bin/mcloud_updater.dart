import 'dart:io';

import 'package:mcloud_updater/updater_core.dart';

class UpdaterLogger {
  UpdaterLogger() {
    final appData = Platform.environment['APPDATA'] ??
        Platform.environment['LOCALAPPDATA'] ??
        Directory.systemTemp.path;
    _logFile = File('$appData${Platform.pathSeparator}mCloudUpdater.log');
  }

  late final File _logFile;

  void log(String message) {
    final line = '${DateTime.now().toIso8601String()} | $message';
    stdout.writeln(line);
    try {
      _logFile.writeAsStringSync(
        '$line${Platform.lineTerminator}',
        mode: FileMode.append,
      );
    } catch (_) {}
  }
}

Future<void> main(List<String> args) async {
  final logger = UpdaterLogger();
  final parsed = _parseArgs(args);

  final repo = parsed['repo'] ?? '';
  final currentVersion = parsed['current-version'] ?? '0.0.0';
  final appDir = parsed['app-dir'] ?? Directory.current.path;
  final appExe = parsed['app-exe'] ?? 'mCloudAgent.exe';
  final targetPid = int.tryParse(parsed['pid'] ?? '');
  final checkOnly = parsed.containsKey('check-only');
  final launchMinimized = parsed.containsKey('minimized');

  logger.log(
    'mCloudUpdater started (repo=$repo, current=$currentVersion, appDir=$appDir, pid=$targetPid, checkOnly=$checkOnly)',
  );

  if (repo.isEmpty) {
    logger.log('ERROR: --repo <owner/repo> is required.');
    exitCode = 2;
    return;
  }

  try {
    final release = await fetchLatestGitHubRelease(repo);
    if (release == null) {
      logger.log('No release found or GitHub unreachable for $repo.');
      exitCode = 1;
      return;
    }

    logger.log('Latest GitHub release: ${release.tagName} (${release.version})');
    if (!isNewerVersion(release.version, currentVersion)) {
      logger.log('Already up to date ($currentVersion >= ${release.version}).');
      exitCode = 0;
      return;
    }

    final asset = selectBestWindowsAsset(release.assets);
    if (asset == null) {
      logger.log('ERROR: Release ${release.tagName} has no .zip or .exe asset.');
      exitCode = 3;
      return;
    }

    if (checkOnly) {
      stdout.writeln('UPDATE_AVAILABLE|${release.version}|${asset.downloadUrl}');
      exitCode = 10;
      return;
    }

    final workDir = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}mcloud_update_${DateTime.now().millisecondsSinceEpoch}',
    );
    workDir.createSync(recursive: true);

    try {
      final downloadPath =
          '${workDir.path}${Platform.pathSeparator}${asset.name}';
      logger.log('Downloading ${asset.name} from ${asset.downloadUrl}...');
      final downloaded = await downloadAssetToFile(
        asset.downloadUrl,
        downloadPath,
      );
      logger.log('Downloaded ${downloaded.lengthSync()} bytes.');

      // Ensure mCloudAgent is completely shut down before overwriting files
      await _waitForAndTerminateApp(
        logger: logger,
        pid: targetPid,
        exeName: appExe,
      );

      if (asset.name.toLowerCase().endsWith('.zip')) {
        final stagingDir = Directory(
          '${workDir.path}${Platform.pathSeparator}extracted',
        );
        logger.log('Extracting ${asset.name} into $appDir...');
        await extractAndInstallZip(
          zipFile: downloaded,
          targetDir: Directory(appDir),
          stagingDir: stagingDir,
        );
        logger.log('Files updated successfully.');

        final relaunchPath = '$appDir${Platform.pathSeparator}$appExe';
        if (File(relaunchPath).existsSync()) {
          logger.log('Relaunching $relaunchPath...');
          await Process.start(
            relaunchPath,
            launchMinimized ? ['--minimized'] : const [],
            workingDirectory: appDir,
            mode: ProcessStartMode.detached,
          );
        }
      } else if (asset.name.toLowerCase().endsWith('.exe')) {
        logger.log('Launching installer ${downloaded.path}...');
        await Process.start(
          downloaded.path,
          ['/SILENT', '/CLOSEAPPLICATIONS'],
          mode: ProcessStartMode.detached,
        );
      }

      logger.log('Update to ${release.version} finished.');
    } finally {
      try {
        if (workDir.existsSync()) workDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  } catch (e, st) {
    logger.log('ERROR during update: $e\n$st');
    exitCode = 1;
  }
}

Future<void> _waitForAndTerminateApp({
  required UpdaterLogger logger,
  required int? pid,
  required String exeName,
}) async {
  // Give mCloudAgent a moment to exit cleanly after spawning the updater
  if (pid != null) {
    for (var i = 0; i < 20; i++) {
      if (!await _isPidRunning(pid)) {
        logger.log('Process PID $pid exited cleanly.');
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (await _isPidRunning(pid)) {
      logger.log('Terminating PID $pid so locked files can be replaced...');
      await Process.run('taskkill', ['/F', '/T', '/PID', '$pid']);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  // Also ensure no other running instance of mCloudAgent holds file locks
  await Process.run('taskkill', ['/F', '/IM', exeName]);
  await Future<void>.delayed(const Duration(milliseconds: 400));
}

Future<bool> _isPidRunning(int pid) async {
  final res = await Process.run(
    'tasklist',
    ['/FI', 'PID eq $pid', '/FO', 'CSV', '/NH'],
  );
  return res.stdout.toString().contains('"$pid"');
}

Map<String, String> _parseArgs(List<String> args) {
  final map = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (!arg.startsWith('--')) continue;
    final key = arg.substring(2);
    if (i + 1 < args.length && !args[i + 1].startsWith('--')) {
      map[key] = args[i + 1];
      i++;
    } else {
      map[key] = 'true';
    }
  }
  return map;
}
