import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'log_service.dart';
import 'win32_bridge.dart';

class CdpAuthResult {
  const CdpAuthResult({
    required this.fedAuth,
    required this.rtFa,
    required this.host,
    required this.finalUrl,
  });

  final String fedAuth;
  final String rtFa;
  final String host;
  final String finalUrl;
}

class EdgeCdpAuthService {
  EdgeCdpAuthService(this._log, this._win32);

  final LogService _log;
  final Win32Bridge _win32;
  final Random _random = Random();

  static const List<String> _httpMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _httpWeekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  String? findEdgePath() {
    final env = Platform.environment;
    final candidates = <String>[
      if (env['ProgramFiles(x86)'] != null)
        '${env['ProgramFiles(x86)']}\\Microsoft\\Edge\\Application\\msedge.exe',
      if (env['ProgramFiles'] != null)
        '${env['ProgramFiles']}\\Microsoft\\Edge\\Application\\msedge.exe',
      if (env['LOCALAPPDATA'] != null)
        '${env['LOCALAPPDATA']}\\Microsoft\\Edge\\Application\\msedge.exe',
    ];
    for (final path in candidates) {
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  /// Dedicated persistent Edge profile so the user only needs to sign in once
  /// on non-PRT machines; subsequent refreshes run silently in headless Edge.
  Directory _getPersistentProfileDir() {
    final localAppData = Platform.environment['LOCALAPPDATA'] ??
        Directory.systemTemp.path;
    final dir = Directory('$localAppData${Platform.pathSeparator}mCloudAgent${Platform.pathSeparator}EdgeProfile');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  Future<CdpAuthResult?> authenticate({
    required String url,
    required String edgePath,
    required int waitSeconds,
    required bool fallbackToVisibleAuth,
    required int visibleAuthTimeout,
    void Function()? onWaitingManualLogin,
    bool Function()? isCancelled,
  }) async {
    // 1. Always try completely invisible headless Edge first (uses PRT or saved EdgeProfile session)
    final silentResult = await _getCookiesViaCdp(
      url: url,
      edgePath: edgePath,
      headless: true,
      waitSeconds: waitSeconds,
      manualTimeoutSeconds: visibleAuthTimeout,
      isCancelled: isCancelled,
    );
    if (silentResult != null) return silentResult;
    if (isCancelled?.call() ?? false) return null;

    // 2. Only launch a visible Edge window if interaction is required
    if (fallbackToVisibleAuth) {
      _log.info('Interactive sign-in required - opening Edge window...');
      onWaitingManualLogin?.call();
      final manualResult = await _getCookiesViaCdp(
        url: url,
        edgePath: edgePath,
        headless: false,
        waitSeconds: waitSeconds,
        manualTimeoutSeconds: visibleAuthTimeout,
        isCancelled: isCancelled,
      );
      if (manualResult != null) return manualResult;
    }

    _log.error('Authentication failed for $url');
    return null;
  }

  Future<CdpAuthResult?> _getCookiesViaCdp({
    required String url,
    required String edgePath,
    required bool headless,
    required int waitSeconds,
    required int manualTimeoutSeconds,
    bool Function()? isCancelled,
  }) async {
    final uri = Uri.parse(url);
    final spHost = uri.host;
    final debugPort = 9200 + _random.nextInt(200);
    final profileDir = _getPersistentProfileDir();
    Process? edgeProc;
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3);

    try {
      // Ensure no leftover Edge process from a previous attempt holds the profile lock
      await _terminateProfileEdgeProcesses(profileDir.path);

      final args = <String>[
        '--remote-debugging-port=$debugPort',
        '--user-data-dir=${profileDir.path}',
        '--no-first-run',
        '--no-default-browser-check',
        '--disable-features=msEdgeInterstitialRedirectToNTP',
        if (headless) ...[
          '--headless=new',
          '--disable-gpu',
          '--window-position=-32000,-32000',
          '--window-size=800,600',
        ],
        url,
      ];

      edgeProc = await Process.start(edgePath, args);
      _log.info(
        'Edge launched (PID ${edgeProc.pid}, port $debugPort, headless=$headless)',
      );

      await Future<void>.delayed(const Duration(seconds: 2));
      var cdpReady = false;
      for (var i = 0; i < 15; i++) {
        if (isCancelled?.call() ?? false) return null;
        try {
          final req = await httpClient.get(
            '127.0.0.1',
            debugPort,
            '/json/version',
          );
          final resp = await req.close();
          await resp.drain<void>();
          if (resp.statusCode == 200) {
            cdpReady = true;
            break;
          }
        } catch (_) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }

      if (!cdpReady) {
        _log.error('CDP endpoint not available after 17 seconds');
        return null;
      }

      final maxWait = headless ? waitSeconds + 4 : manualTimeoutSeconds;
      if (headless) {
        _log.info('Checking silent M365 session (up to ${maxWait}s)...');
      } else {
        _log.info('Waiting for user sign-in (timeout: ${maxWait}s)...');
      }

      final deadline = DateTime.now().add(Duration(seconds: maxWait));
      String? fedAuth;
      String? rtFa;
      String? pageUrl;

      while (DateTime.now().isBefore(deadline)) {
        if (isCancelled?.call() ?? false) return null;

        try {
          final pages = await _fetchCdpPages(httpClient, debugPort);
          final spPage = pages.cast<Map<String, dynamic>?>().firstWhere(
            (p) {
              final pUrl = (p?['url'] as String?) ?? '';
              final ws = p?['webSocketDebuggerUrl'] as String?;
              return pUrl.startsWith('https://$spHost/') &&
                  ws != null &&
                  ws.isNotEmpty;
            },
            orElse: () => null,
          );

          if (spPage != null) {
            final wsUrl = spPage['webSocketDebuggerUrl'] as String;
            pageUrl = spPage['url'] as String;
            final cookies = await _getCdpCookiesForHost(wsUrl, spHost);
            if (cookies != null) {
              for (final c in cookies) {
                if (c['name'] == 'FedAuth') {
                  fedAuth = c['value'] as String?;
                } else if (c['name'] == 'rtFa') {
                  rtFa = c['value'] as String?;
                }
              }
              if (fedAuth != null &&
                  fedAuth.isNotEmpty &&
                  rtFa != null &&
                  rtFa.isNotEmpty) {
                break;
              }
              fedAuth = null;
              rtFa = null;
            }
          }
        } catch (_) {}

        await Future<void>.delayed(const Duration(milliseconds: 1200));
      }

      if (fedAuth == null || rtFa == null || pageUrl == null) {
        if (headless) {
          _log.warning('Silent session check did not complete within ${maxWait}s');
        } else {
          _log.error('Manual sign-in timed out after ${maxWait}s');
        }
        return null;
      }

      _log.info('Authenticated: $pageUrl');
      return CdpAuthResult(
        fedAuth: fedAuth,
        rtFa: rtFa,
        host: spHost,
        finalUrl: pageUrl,
      );
    } catch (e) {
      _log.error('CDP authentication error: $e');
      return null;
    } finally {
      // Gracefully ask Edge to flush cookies and close ALL child processes/windows
      await _closeBrowserGracefully(httpClient, debugPort);
      httpClient.close(force: true);

      if (edgeProc != null) {
        try {
          await Process.run('taskkill', ['/F', '/T', '/PID', '${edgeProc.pid}']);
        } catch (_) {}
      }
      await _terminateProfileEdgeProcesses(profileDir.path);
    }
  }

  Future<void> _closeBrowserGracefully(HttpClient client, int port) async {
    WebSocket? ws;
    try {
      final req = await client
          .get('127.0.0.1', port, '/json/version')
          .timeout(const Duration(seconds: 2));
      final resp = await req.close().timeout(const Duration(seconds: 2));
      final body = await utf8.decoder.bind(resp).join();
      final info = jsonDecode(body) as Map<String, dynamic>;
      final browserWs = info['webSocketDebuggerUrl'] as String?;
      if (browserWs != null && browserWs.isNotEmpty) {
        ws = await WebSocket.connect(browserWs)
            .timeout(const Duration(seconds: 2));
        ws.add(jsonEncode({'id': 99, 'method': 'Browser.close'}));
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
    } catch (_) {
      // Best-effort graceful close before taskkill fallback
    } finally {
      try {
        await ws?.close();
      } catch (_) {}
    }
  }

  Future<void> _terminateProfileEdgeProcesses(String profilePath) async {
    try {
      final escPath = profilePath.replaceAll("'", "''");
      await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        '''
Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue |
  Where-Object { \$_.CommandLine -like "*$escPath*" } |
  ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -ErrorAction SilentlyContinue }
''',
      ]);
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> _fetchCdpPages(
    HttpClient client,
    int port,
  ) async {
    final req = await client.get('127.0.0.1', port, '/json');
    final resp = await req.close();
    final body = await utf8.decoder.bind(resp).join();
    final decoded = jsonDecode(body);
    if (decoded is List) {
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>?> _getCdpCookiesForHost(
    String wsUrl,
    String spHost,
  ) async {
    WebSocket? ws;
    try {
      ws = await WebSocket.connect(wsUrl).timeout(const Duration(seconds: 10));
      final payload = jsonEncode({
        'id': 1,
        'method': 'Network.getCookies',
        'params': {
          'urls': ['https://$spHost/'],
        },
      });
      ws.add(payload);

      final responseText = await ws.first.timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(responseText as String) as Map<String, dynamic>;
      final result = decoded['result'] as Map<String, dynamic>?;
      final cookies = result?['cookies'] as List<dynamic>?;
      if (cookies == null) return null;
      return cookies.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return null;
    } finally {
      try {
        await ws?.close();
      } catch (_) {}
    }
  }

  bool injectWinInetCookies({
    required String spHost,
    required String fedAuth,
    required String rtFa,
  }) {
    final expiry = _formatHttpDate(
      DateTime.now().toUtc().add(const Duration(days: 5)),
    );
    try {
      final fedAuthUrl = 'https://$spHost';
      _win32.setWinInetCookie(
        fedAuthUrl,
        'FedAuth',
        '$fedAuth;Expires=$expiry;secure',
      );
      _log.info('FedAuth cookie set for $fedAuthUrl');

      final parts = spHost.split('.');
      final baseDomain =
          parts.length >= 2 ? parts.sublist(parts.length - 2).join('.') : spHost;
      final rtFaUrl = 'https://$baseDomain';
      final rtFaData = '$rtFa;Expires=$expiry;secure';

      _win32.setWinInetCookie(rtFaUrl, 'rtFa', rtFaData);
      _win32.setWinInetCookie(fedAuthUrl, 'rtFa', rtFaData);

      final verified = _win32.getWinInetCookies(fedAuthUrl);
      if (verified != null &&
          verified.contains('FedAuth=') &&
          verified.contains('rtFa=')) {
        _log.info('Cookie injection verified for $spHost');
      } else {
        _log.warning('Cookie verification inconclusive for $spHost');
      }
      return true;
    } catch (e) {
      _log.error('Cookie injection failed for $spHost: $e');
      return false;
    }
  }

  String _formatHttpDate(DateTime utc) {
    final wd = _httpWeekdays[utc.weekday - 1];
    final dd = utc.day.toString().padLeft(2, '0');
    final mon = _httpMonths[utc.month - 1];
    final yyyy = utc.year.toString().padLeft(4, '0');
    final hh = utc.hour.toString().padLeft(2, '0');
    final mm = utc.minute.toString().padLeft(2, '0');
    final ss = utc.second.toString().padLeft(2, '0');
    return '$wd, $dd $mon $yyyy $hh:$mm:$ss GMT';
  }
}
