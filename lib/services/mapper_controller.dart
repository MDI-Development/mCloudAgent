import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/drive_status.dart';
import '../models/mapper_config.dart';
import 'config_service.dart';
import 'drive_mapper_service.dart';
import 'edge_cdp_auth.dart';
import 'log_service.dart';
import 'update_service.dart';
import 'win32_bridge.dart';

enum TrayVisualState { connected, connecting, disconnected }

class MapperController extends ChangeNotifier {
  MapperController({
    required this.logService,
    required this.win32Bridge,
    required this.configService,
    required this.authService,
    required this.driveMapperService,
    UpdateService? updateService,
  }) : updateService = updateService ?? UpdateService(logService, win32Bridge);

  final LogService logService;
  final Win32Bridge win32Bridge;
  final ConfigService configService;
  final EdgeCdpAuthService authService;
  final DriveMapperService driveMapperService;
  final UpdateService updateService;

  MapperConfig _config = const MapperConfig();
  DriveConnectionState _driveState = DriveConnectionState.disconnected;
  ConnectionStage _stage = ConnectionStage.idle;
  double _progress = 0.0;
  bool _isConnecting = false;
  bool _cancelRequested = false;
  bool _isManualConnectFlow = false;
  bool _isManuallyPaused = false;
  String _stageDetail = '';
  String? _lastError;
  DateTime? _lastAuthTime;
  DateTime? _lastConnectedAt;
  DeviceAuthState _deviceState = const DeviceAuthState();
  Timer? _monitorTimer;
  Timer? _updateTimer;
  bool _monitorTickBusy = false;
  AvailableUpdate? _availableUpdate;
  bool _isCheckingUpdate = false;
  String? _updateStatusMessage;
  final Random _random = Random();

  void Function(TrayVisualState state, String tooltip)? onTrayStateChanged;
  Future<void> Function()? onShutdownForUpdate;
  Future<bool> Function()? isWindowHiddenToTray;

  MapperConfig get config => _config;
  DriveConnectionState get driveState => _driveState;
  ConnectionStage get stage => _stage;
  double get progress => _progress;
  bool get isConnecting => _isConnecting;
  bool get isManualConnectFlow => _isManualConnectFlow;
  bool get isManuallyPaused => _isManuallyPaused;
  String get stageDetail => _stageDetail;
  String? get lastError => _lastError;
  DateTime? get lastAuthTime => _lastAuthTime;
  DateTime? get lastConnectedAt => _lastConnectedAt;
  DeviceAuthState get deviceState => _deviceState;
  AvailableUpdate? get availableUpdate => _availableUpdate;
  bool get isCheckingUpdate => _isCheckingUpdate;
  String? get updateStatusMessage => _updateStatusMessage;

  TrayVisualState get trayVisualState {
    if (_isConnecting) return TrayVisualState.connecting;
    if (_driveState == DriveConnectionState.connected) {
      return TrayVisualState.connected;
    }
    return TrayVisualState.disconnected;
  }

  String get trayTooltip {
    final letter = _config.normalizedDriveLetter;
    final updateTag = _availableUpdate != null
        ? ' • Update v${_availableUpdate!.version}'
        : '';
    if (_isConnecting) return 'mCloud Agent - ${_stage.title}';
    if (_driveState == DriveConnectionState.connected) {
      return 'mCloud Agent - $letter Connected$updateTag';
    }
    if (_driveState == DriveConnectionState.manuallyDisconnected) {
      return 'mCloud Agent - $letter Paused$updateTag';
    }
    return 'mCloud Agent - $letter Disconnected$updateTag';
  }

  Future<void> initialize() async {
    _config = await configService.load();
    logService.configure(maxLocalLogSizeMB: 2);

    final user = Platform.environment['USERNAME'] ?? 'user';
    final pc = Platform.environment['COMPUTERNAME'] ?? 'PC';
    logService.info(
      '===== mCloud Agent v${MapperConfig.appVersion} - $user on $pc =====',
    );

    _driveState = driveMapperService.isDriveHealthy(_config)
        ? DriveConnectionState.connected
        : DriveConnectionState.disconnected;
    _emitTrayUpdate();
    notifyListeners();

    await connect(isManual: false);

    _scheduleNextMonitorTick();
    _scheduleUpdateChecks();
    if (_config.updateAction != UpdateCheckAction.disabled &&
        _config.normalizedGithubRepo.contains('/')) {
      unawaited(checkForUpdates());
    }
  }

  void _setStage(ConnectionStage stage, double progress, [String detail = '']) {
    _stage = stage;
    _progress = progress.clamp(0.0, 1.0);
    _stageDetail = detail.isEmpty ? stage.subtitle : detail;
    _emitTrayUpdate();
    notifyListeners();
  }

  void _emitTrayUpdate() {
    onTrayStateChanged?.call(trayVisualState, trayTooltip);
  }

  Future<void> connect({
    bool isManual = true,
    String? previousDriveLetter,
  }) async {
    if (_isConnecting) return;

    _isConnecting = true;
    _cancelRequested = false;
    _isManualConnectFlow = isManual;
    _isManuallyPaused = false;
    _lastError = null;
    _driveState = DriveConnectionState.connecting;
    notifyListeners();

    try {
      _setStage(
        ConnectionStage.preparingSystem,
        0.12,
        'Checking WebClient service & Trusted Sites...',
      );

      await driveMapperService.clearInternetData();

      final webClientOk = await driveMapperService.ensureWebClientRunning();
      if (!webClientOk) {
        throw Exception('WebClient (WebDAV) service is not running');
      }

      final edgePath = authService.findEdgePath();
      if (edgePath == null) {
        throw Exception('Microsoft Edge was not found on this PC');
      }

      _deviceState = await driveMapperService.testDeviceState();
      notifyListeners();

      for (final act in win32Bridge.ensureTrustedSites(_config.normalizedTenant)) {
        logService.info(act);
      }
      win32Bridge.disableIeAutoProxy();

      await driveMapperService
          .removeExistingSharePointMappings(_config.normalizedTenant);

      if (_cancelRequested) throw Exception('Connection cancelled');

      _setStage(
        ConnectionStage.authenticatingEdge,
        0.34,
        'Authenticating to ${_config.sharePointHost}...',
      );

      final result = await authService.authenticate(
        url: _config.sharePointUrl,
        edgePath: edgePath,
        waitSeconds: _config.edgeWaitSeconds,
        fallbackToVisibleAuth: _config.fallbackToVisibleAuth,
        visibleAuthTimeout: _config.visibleAuthTimeout,
        onWaitingManualLogin: () {
          _setStage(
            ConnectionStage.waitingManualLogin,
            0.48,
            'Complete sign-in in the Microsoft Edge window...',
          );
        },
        isCancelled: () => _cancelRequested,
      );

      if (result == null) {
        throw Exception('Authentication failed for ${_config.sharePointHost}');
      }

      _lastAuthTime = DateTime.now();

      _setStage(
        ConnectionStage.injectingCookies,
        0.65,
        'Injecting WinINET session cookies...',
      );
      final injected = authService.injectWinInetCookies(
        spHost: result.host,
        fedAuth: result.fedAuth,
        rtFa: result.rtFa,
      );
      if (!injected) {
        throw Exception('Failed to inject WinINET session cookies');
      }

      if (_cancelRequested) throw Exception('Connection cancelled');

      _setStage(
        ConnectionStage.mountingDrive,
        0.82,
        'Mounting ${_config.normalizedDriveLetter} -> ${_config.normalizedLibrary}...',
      );

      final mapRes = await driveMapperService.mapSharePointDrive(
        _config,
        previousDriveLetter: previousDriveLetter,
      );
      if (!mapRes.success) {
        throw Exception(mapRes.error ?? 'Failed to mount drive');
      }

      _setStage(
        ConnectionStage.finalizing,
        0.95,
        'Applying drive label & mCloud.ico icon...',
      );

      _driveState = DriveConnectionState.connected;
      _lastConnectedAt = DateTime.now();
      _setStage(
        ConnectionStage.completed,
        1.0,
        '${_config.normalizedDriveLetter} (${_config.displayName}) is connected',
      );
    } catch (e) {
      _lastError = e.toString().replaceFirst('Exception: ', '');
      _driveState = DriveConnectionState.error;
      logService.error('Connect error: $_lastError');
      _setStage(ConnectionStage.failed, 0.0, _lastError ?? 'Connection failed');
    } finally {
      _isConnecting = false;
      _emitTrayUpdate();
      notifyListeners();

      if (_stage == ConnectionStage.completed) {
        Future<void>.delayed(const Duration(milliseconds: 2200), () {
          if (!_isConnecting && _stage == ConnectionStage.completed) {
            _stage = ConnectionStage.idle;
            _isManualConnectFlow = false;
            notifyListeners();
          }
        });
      }
    }
  }

  void cancelConnection() {
    if (!_isConnecting) return;
    _cancelRequested = true;
    logService.warning('Connection cancelled by user');
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (_isConnecting) return;
    await driveMapperService.unmapDrive(_config);
    _isManuallyPaused = true;
    _driveState = DriveConnectionState.manuallyDisconnected;
    _stage = ConnectionStage.idle;
    _lastError = null;
    _emitTrayUpdate();
    notifyListeners();
  }

  Future<void> checkHealthNow() async {
    if (_isConnecting || _isManuallyPaused) return;
    final healthy = driveMapperService.isDriveHealthy(_config);
    final next = healthy
        ? DriveConnectionState.connected
        : DriveConnectionState.disconnected;
    if (next != _driveState) {
      _driveState = next;
      _emitTrayUpdate();
      notifyListeners();
    }
  }

  void _scheduleUpdateChecks() {
    _updateTimer?.cancel();
    if (_config.updateAction == UpdateCheckAction.disabled ||
        !_config.normalizedGithubRepo.contains('/')) {
      return;
    }
    _updateTimer = Timer.periodic(_config.updateCadence.duration, (_) {
      unawaited(checkForUpdates());
    });
  }

  Future<void> checkForUpdates({bool userInitiated = false}) async {
    if (_isCheckingUpdate) return;
    if (!_config.normalizedGithubRepo.contains('/')) {
      if (userInitiated) {
        _updateStatusMessage = 'Enter a GitHub repository (owner/repo) first.';
        notifyListeners();
      }
      return;
    }

    _isCheckingUpdate = true;
    if (userInitiated) {
      _updateStatusMessage = 'Checking GitHub for updates...';
    }
    notifyListeners();

    try {
      final update = await updateService.checkForUpdate(_config);
      _availableUpdate = update;

      if (update == null) {
        _updateStatusMessage = 'Up to date (v${MapperConfig.appVersion})';
      } else {
        logService.info(
          'New release found on GitHub: v${update.version} (${update.assetName})',
        );
        _updateStatusMessage = 'Update v${update.version} available';
        _emitTrayUpdate();

        if (!userInitiated &&
            _config.updateAction == UpdateCheckAction.installAutomatically) {
          await installAvailableUpdate();
        }
      }
    } finally {
      _isCheckingUpdate = false;
      notifyListeners();
    }
  }

  Future<void> installAvailableUpdate() async {
    final hidden = await (isWindowHiddenToTray?.call() ?? Future.value(false));
    final launched = updateService.launchStandaloneUpdater(
      config: _config,
      launchMinimized: hidden,
    );
    if (!launched) {
      _updateStatusMessage =
          'Could not start mCloudUpdater.exe. Check Activity Logs.';
      notifyListeners();
      return;
    }
    logService.info('Shutting down mCloud Agent so updater can install update...');
    if (onShutdownForUpdate != null) {
      await onShutdownForUpdate!();
    } else {
      exit(0);
    }
  }

  void _scheduleNextMonitorTick() {
    _monitorTimer?.cancel();
    final seconds = 6 + _random.nextInt(10);
    _monitorTimer = Timer(Duration(seconds: seconds), _onMonitorTick);
  }

  Future<void> _onMonitorTick() async {
    if (_monitorTickBusy || _isConnecting) {
      _scheduleNextMonitorTick();
      return;
    }

    _monitorTickBusy = true;
    try {
      if (_config.autoMonitor &&
          !_isManuallyPaused &&
          _config.reauthIntervalHours > 0 &&
          _lastAuthTime != null) {
        final hoursSinceAuth =
            DateTime.now().difference(_lastAuthTime!).inMinutes / 60.0;
        if (hoursSinceAuth >= _config.reauthIntervalHours) {
          logService.info(
            'Proactive re-auth (${_config.reauthIntervalHours}h interval elapsed)',
          );
          await connect(isManual: false);
          return;
        }
      }

      final healthy = driveMapperService.isDriveHealthy(_config);

      if (_isManuallyPaused) {
        if (healthy) {
          _isManuallyPaused = false;
          _driveState = DriveConnectionState.connected;
          _lastConnectedAt = DateTime.now();
          _emitTrayUpdate();
          notifyListeners();
        }
        return;
      }

      if (!healthy) {
        if (_driveState == DriveConnectionState.connected) {
          logService.warning(
            '${_config.normalizedDriveLetter} appears disconnected - checking connectivity...',
          );
        }
        _driveState = DriveConnectionState.disconnected;
        _emitTrayUpdate();
        notifyListeners();

        if (_config.autoMonitor) {
          final reachable =
              await driveMapperService.testTcp443(_config.sharePointHost);
          if (reachable) {
            logService.info(
              '${_config.sharePointHost} reachable - auto-remapping ${_config.normalizedDriveLetter}',
            );
            await connect(isManual: false);
          }
        }
      } else if (_driveState != DriveConnectionState.connected) {
        _driveState = DriveConnectionState.connected;
        _emitTrayUpdate();
        notifyListeners();
      }
    } finally {
      _monitorTickBusy = false;
      _scheduleNextMonitorTick();
    }
  }

  Future<void> updateSettings({
    required String tenantName,
    required String libraryName,
    required String driveLetter,
    required String displayName,
    required bool startWithWindows,
    required bool autoMonitor,
    String? githubRepo,
    UpdateCheckCadence? updateCadence,
    UpdateCheckAction? updateAction,
    bool reconnectNow = true,
  }) async {
    final prevLetter = _config.normalizedDriveLetter;
    final nextConfig = _config.copyWith(
      tenantName:
          tenantName.trim().isEmpty ? _config.tenantName : tenantName.trim(),
      libraryName:
          libraryName.trim().isEmpty ? 'Shared Documents' : libraryName.trim(),
      driveLetter: driveLetter.trim().isEmpty ? 'Z:' : driveLetter.trim(),
      displayName: displayName.trim().isEmpty ? 'mCloud' : displayName.trim(),
      startWithWindows: startWithWindows,
      autoMonitor: autoMonitor,
      githubRepo: githubRepo?.trim() ?? _config.githubRepo,
      updateCadence: updateCadence ?? _config.updateCadence,
      updateAction: updateAction ?? _config.updateAction,
    );

    _config = nextConfig;
    await configService.save(nextConfig);
    _scheduleUpdateChecks();
    logService.info(
      'Settings saved: ${nextConfig.sharePointUrl} -> ${nextConfig.normalizedDriveLetter}',
    );
    notifyListeners();

    if (reconnectNow) {
      await connect(
        isManual: true,
        previousDriveLetter:
            prevLetter != nextConfig.normalizedDriveLetter ? prevLetter : null,
      );
    }
  }

  @override
  void dispose() {
    _monitorTimer?.cancel();
    _updateTimer?.cancel();
    super.dispose();
  }
}
