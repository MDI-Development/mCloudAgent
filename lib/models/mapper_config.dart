import 'dart:convert';

class MapperConfig {
  const MapperConfig({
    this.tenantName = 'mdiprop',
    this.libraryName = 'Shared Documents',
    this.driveLetter = 'Z:',
    this.displayName = 'mCloud',
    this.autoMonitor = true,
    this.startWithWindows = false,
    this.startMinimizedToTray = true,
    this.edgeWaitSeconds = 10,
    this.fallbackToVisibleAuth = true,
    this.visibleAuthTimeout = 300,
    this.reauthIntervalHours = 12,
  });

  static const String appName = 'mCloud Agent';
  static const String appVersion = '1.0.0';

  final String tenantName;
  final String libraryName;
  final String driveLetter;
  final String displayName;
  final bool autoMonitor;
  final bool startWithWindows;
  final bool startMinimizedToTray;
  final int edgeWaitSeconds;
  final bool fallbackToVisibleAuth;
  final int visibleAuthTimeout;
  final int reauthIntervalHours;

  String get normalizedTenant => tenantName
      .trim()
      .toLowerCase()
      .replaceAll('https://', '')
      .replaceAll('http://', '')
      .replaceAll('.sharepoint.com', '')
      .replaceAll('.onmicrosoft.com', '')
      .split('/')
      .first;

  String get normalizedLibrary {
    var lib = libraryName.trim();
    // If user pasted a full SharePoint URL, extract the relative library/folder path
    final uri = Uri.tryParse(lib);
    if (uri != null &&
        uri.hasScheme &&
        uri.host.toLowerCase().contains('sharepoint.com')) {
      lib = Uri.decodeFull(uri.path);
    }
    lib = lib.replaceAll(r'\', '/');
    while (lib.startsWith('/')) {
      lib = lib.substring(1);
    }
    while (lib.endsWith('/')) {
      lib = lib.substring(0, lib.length - 1);
    }
    return lib.isEmpty ? 'Shared Documents' : lib;
  }

  String get normalizedDriveLetter {
    final trimmed = driveLetter.trim().toUpperCase();
    if (trimmed.isEmpty) return 'Z:';
    return trimmed.endsWith(':') ? trimmed : '${trimmed[0]}:';
  }

  String get driveLetterChar => normalizedDriveLetter[0];

  String get sharePointHost => '$normalizedTenant.sharepoint.com';

  String get sharePointUrl => 'https://$sharePointHost/$normalizedLibrary';

  String get webDavUncPath {
    final libPath = normalizedLibrary.replaceAll('/', r'\');
    return '\\\\$sharePointHost@SSL\\DavWWWRoot\\$libPath';
  }

  MapperConfig copyWith({
    String? tenantName,
    String? libraryName,
    String? driveLetter,
    String? displayName,
    bool? autoMonitor,
    bool? startWithWindows,
    bool? startMinimizedToTray,
    int? edgeWaitSeconds,
    bool? fallbackToVisibleAuth,
    int? visibleAuthTimeout,
    int? reauthIntervalHours,
  }) {
    return MapperConfig(
      tenantName: tenantName ?? this.tenantName,
      libraryName: libraryName ?? this.libraryName,
      driveLetter: driveLetter ?? this.driveLetter,
      displayName: displayName ?? this.displayName,
      autoMonitor: autoMonitor ?? this.autoMonitor,
      startWithWindows: startWithWindows ?? this.startWithWindows,
      startMinimizedToTray: startMinimizedToTray ?? this.startMinimizedToTray,
      edgeWaitSeconds: edgeWaitSeconds ?? this.edgeWaitSeconds,
      fallbackToVisibleAuth:
          fallbackToVisibleAuth ?? this.fallbackToVisibleAuth,
      visibleAuthTimeout: visibleAuthTimeout ?? this.visibleAuthTimeout,
      reauthIntervalHours: reauthIntervalHours ?? this.reauthIntervalHours,
    );
  }

  Map<String, dynamic> toJson() => {
    'tenantName': tenantName,
    'libraryName': libraryName,
    'driveLetter': driveLetter,
    'displayName': displayName,
    'autoMonitor': autoMonitor,
    'startWithWindows': startWithWindows,
    'startMinimizedToTray': startMinimizedToTray,
    'edgeWaitSeconds': edgeWaitSeconds,
    'fallbackToVisibleAuth': fallbackToVisibleAuth,
    'visibleAuthTimeout': visibleAuthTimeout,
    'reauthIntervalHours': reauthIntervalHours,
  };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory MapperConfig.fromJson(Map<String, dynamic> json) {
    return MapperConfig(
      tenantName:
          (json['tenantName'] as String?) ??
          (json['O365CustomerName'] as String?) ??
          'mdiprop',
      libraryName: (json['libraryName'] as String?) ?? 'Shared Documents',
      driveLetter: (json['driveLetter'] as String?) ?? 'Z:',
      displayName: (json['displayName'] as String?) ?? 'mCloud',
      autoMonitor: (json['autoMonitor'] as bool?) ?? true,
      startWithWindows: (json['startWithWindows'] as bool?) ?? false,
      startMinimizedToTray: (json['startMinimizedToTray'] as bool?) ?? true,
      edgeWaitSeconds: (json['edgeWaitSeconds'] as int?) ?? 10,
      fallbackToVisibleAuth:
          (json['fallbackToVisibleAuth'] as bool?) ?? true,
      visibleAuthTimeout: (json['visibleAuthTimeout'] as int?) ?? 300,
      reauthIntervalHours: (json['reauthIntervalHours'] as int?) ?? 12,
    );
  }
}
