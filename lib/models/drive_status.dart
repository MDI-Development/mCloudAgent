enum DriveConnectionState {
  disconnected,
  manuallyDisconnected,
  connecting,
  connected,
  error;

  String get label => switch (this) {
    DriveConnectionState.disconnected => 'Disconnected',
    DriveConnectionState.manuallyDisconnected => 'Manually Disconnected',
    DriveConnectionState.connecting => 'Connecting...',
    DriveConnectionState.connected => 'Connected',
    DriveConnectionState.error => 'Connection Failed',
  };

  bool get isHealthy => this == DriveConnectionState.connected;
}

enum ConnectionStage {
  idle(0, 'Ready', 'Monitoring SharePoint library'),
  preparingSystem(1, 'System Check', 'Preparing network & WebClient'),
  authenticatingEdge(2, 'Cloud Auth', 'Authenticating with Microsoft 365'),
  waitingManualLogin(3, 'Sign In Required', 'Complete sign-in in browser window'),
  injectingCookies(4, 'Session Bridge', 'Securing WebDAV session'),
  mountingDrive(5, 'Mapping Drive', 'Connecting SharePoint folder'),
  finalizing(6, 'Applying Icon', 'Setting drive label & mCloud icon'),
  completed(7, 'Connected', 'SharePoint drive is online'),
  failed(8, 'Connection Failed', 'Unable to connect drive');

  const ConnectionStage(this.stepIndex, this.title, this.subtitle);
  final int stepIndex;
  final String title;
  final String subtitle;

  bool get isActive =>
      this != ConnectionStage.idle &&
      this != ConnectionStage.completed &&
      this != ConnectionStage.failed;
}

class DeviceAuthState {
  const DeviceAuthState({
    this.aadJoined = false,
    this.hasPrt = false,
    this.userEmail,
  });

  final bool aadJoined;
  final bool hasPrt;
  final String? userEmail;
}

enum LogLevel { info, warning, error }

class LogEntry {
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
  });

  final DateTime timestamp;
  final LogLevel level;
  final String message;

  String get formattedLine {
    final prefix = switch (level) {
      LogLevel.info => 'INFO   ',
      LogLevel.warning => 'WARNING',
      LogLevel.error => 'ERROR  ',
    };
    final y = timestamp.year.toString().padLeft(4, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss | $prefix | $message';
  }
}
