import 'dart:io';

import '../models/drive_status.dart';
import '../models/mapper_config.dart';
import 'log_service.dart';
import 'win32_bridge.dart';

class DriveMapperService {
  DriveMapperService(this._log, this._win32);

  final LogService _log;
  final Win32Bridge _win32;

  /// Converts a SharePoint HTTPS library URL into its Windows WebDAV UNC path.
  String urlToWebDavPath(String sourceUrl) {
    var webDav = Uri.decodeFull(sourceUrl.trim());
    webDav = webDav.replaceAll('https://', r'\\');
    webDav = webDav.replaceAll('/_layouts/15/start.aspx#', '');
    webDav = webDav.replaceAll(
      'sharepoint.com',
      r'sharepoint.com@SSL\DavWWWRoot',
    );
    webDav = webDav.replaceAll('/Forms/AllItems.aspx', '');
    webDav = webDav.replaceAll('%27', "'");
    webDav = webDav.replaceAll('/', r'\');
    if (webDav.endsWith(r'\')) {
      webDav = webDav.substring(0, webDav.length - 1);
    }
    return webDav;
  }

  Future<bool> testTcp443(
    String host, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    Socket? socket;
    try {
      socket = await Socket.connect(host, 443, timeout: timeout);
      return true;
    } catch (_) {
      return false;
    } finally {
      try {
        await socket?.close();
      } catch (_) {}
    }
  }

  Future<DeviceAuthState> testDeviceState() async {
    try {
      final res = await Process.run('dsregcmd', ['/status']);
      final out = res.stdout.toString();
      final joined = RegExp(r'AzureAdJoined\s*:\s*YES', caseSensitive: false)
          .hasMatch(out);
      final prt =
          RegExp(r'AzureAdPrt\s*:\s*YES', caseSensitive: false).hasMatch(out);
      final emailMatch = RegExp(r'UserEmail\s*:\s*(\S+)').firstMatch(out);
      return DeviceAuthState(
        aadJoined: joined,
        hasPrt: prt,
        userEmail: emailMatch?.group(1),
      );
    } catch (_) {
      return const DeviceAuthState();
    }
  }

  Future<String> getWebClientStatus() async {
    try {
      final q = await Process.run('sc', ['query', 'WebClient']);
      final qOut = q.stdout.toString();
      if (q.exitCode != 0 && qOut.contains('1060')) {
        return 'Not Installed';
      }
      if (qOut.contains('RUNNING')) return 'Running';
      if (qOut.contains('START_PENDING')) return 'Starting';
      return 'Stopped';
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<bool> ensureWebClientRunning() async {
    final status = await getWebClientStatus();
    if (status == 'Not Installed') {
      _log.error('WebClient service is not installed on this PC');
      return false;
    }
    if (status == 'Running') {
      _log.info('WebClient service is running');
      return true;
    }

    _log.warning('WebClient service is $status - starting via ETW trigger...');
    if (!_win32.triggerWebClientEtw()) {
      await Process.run('sc', ['start', 'WebClient']);
    }

    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (await getWebClientStatus() == 'Running') {
        _log.info('WebClient service started');
        return true;
      }
    }

    _log.error('WebClient service failed to start');
    return false;
  }

  Future<void> clearInternetData() async {
    try {
      _log.info('Clearing WinINET cookies and cache...');
      final sysRoot = Platform.environment['SystemRoot'] ?? r'C:\Windows';
      await Process.run(
        '$sysRoot\\System32\\rundll32.exe',
        ['InetCpl.cpl,ClearMyTracksByProcess', '10'],
      );
      await Future<void>.delayed(const Duration(seconds: 2));
    } catch (e) {
      _log.warning('Failed to clear browser data: $e');
    }
  }

  Future<void> removeExistingSharePointMappings(String normalizedTenant) async {
    try {
      final res = await Process.run('net', ['use']);
      final lines = res.stdout.toString().split(RegExp(r'\r?\n'));
      final rowRegex = RegExp(
        r'^(OK|Disconnected|Unavailable|Reconnecting)?\s*([A-Za-z]:)?\s*(\\\\[^\s]+(?:\s+[^\s]+)*?)\s{2,}(.+)$',
      );
      for (final raw in lines) {
        final m = rowRegex.firstMatch(raw.trim());
        if (m == null) continue;
        final local = (m.group(2) ?? '').trim();
        final remote = (m.group(3) ?? '').trim().toLowerCase();
        if (remote.contains('$normalizedTenant.sharepoint.com')) {
          final target = local.isNotEmpty ? local : remote;
          await Process.run('net', ['use', target, '/DELETE', '/Y']);
        }
      }
    } catch (_) {}
  }

  Future<({bool success, String? error})> mapSharePointDrive(
    MapperConfig config, {
    String? previousDriveLetter,
  }) async {
    final driveLetter = config.normalizedDriveLetter;
    final webDavPath = config.webDavUncPath;

    // If drive letter changed, clean up old icon key and old mapping
    if (previousDriveLetter != null &&
        previousDriveLetter.isNotEmpty &&
        previousDriveLetter.toUpperCase() != driveLetter) {
      _win32.removeMappedDriveIcon(previousDriveLetter);
      await Process.run('net', ['use', previousDriveLetter, '/DELETE', '/Y']);
    }

    _log.info('Mapping $driveLetter -> $webDavPath');
    await Process.run('net', ['use', driveLetter, '/DELETE', '/Y']);

    // Prime WebDAV connection first
    final prime = await Process.run(
      'net',
      ['use', webDavPath, '/PERSISTENT:YES'],
    );
    _logNetUseResult(prime, driveLetter, webDavPath);

    // Mount drive letter
    await Process.run('net', ['use', driveLetter, '/DELETE', '/Y']);
    final mount = await Process.run(
      'net',
      ['use', driveLetter, webDavPath, '/PERSISTENT:YES'],
    );
    final errMsg = _logNetUseResult(mount, driveLetter, webDavPath);

    final mountedOk = Directory('$driveLetter\\').existsSync() ||
        Directory(webDavPath).existsSync();

    if (mountedOk && mount.exitCode == 0) {
      _win32.setDriveLabel(driveLetter, webDavPath, config.displayName);
      final iconPath = _win32.resolveBundledDriveIconPath();
      if (iconPath != null) {
        final iconResult = _win32.setMappedDriveIcon(driveLetter, iconPath);
        _log.info('Drive icon for $driveLetter ($iconPath): $iconResult');
      }
      _log.info('$driveLetter mapped successfully');
      return (success: true, error: null);
    }

    _log.error('Mapping verification failed for $driveLetter');
    return (
      success: false,
      error: errMsg ?? '$driveLetter could not be mapped (exit ${mount.exitCode})',
    );
  }

  Future<void> unmapDrive(MapperConfig config) async {
    final letter = config.normalizedDriveLetter;
    _log.info('Disconnecting drive $letter');
    await Process.run('net', ['use', letter, '/DELETE', '/Y']);
    _win32.removeMappedDriveIcon(letter);
  }

  bool isDriveHealthy(MapperConfig config) {
    final letter = config.normalizedDriveLetter;
    if (!Directory('$letter\\').existsSync()) return false;
    return Directory(config.webDavUncPath).existsSync();
  }

  Future<void> openDriveInExplorer(MapperConfig config) async {
    final target = '${config.normalizedDriveLetter}\\';
    await Process.start('explorer.exe', [target], mode: ProcessStartMode.detached);
  }

  String? _logNetUseResult(
    ProcessResult result,
    String driveLetter,
    String webDavPath,
  ) {
    final out = '${result.stdout}\n${result.stderr}'.trim();
    if (out.contains('error 67')) {
      _log.error('NET USE error 67: WebClient not running or URL not trusted');
    }
    if (out.contains('error 224')) {
      _log.error('NET USE error 224: Trusted sites misconfigured');
    }
    if (result.exitCode != 0) {
      _log.error(
        'NET USE failed: $driveLetter -> $webDavPath (exit ${result.exitCode}) $out',
      );
      return out.isNotEmpty ? out : 'NET USE exited with ${result.exitCode}';
    }
    return null;
  }
}
