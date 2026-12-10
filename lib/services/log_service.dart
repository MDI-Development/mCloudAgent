import 'dart:collection';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/drive_status.dart';

class LogService extends ChangeNotifier {
  LogService({this.maxInMemoryEntries = 1000});

  final int maxInMemoryEntries;
  final ListQueue<LogEntry> _entries = ListQueue<LogEntry>();
  int _maxLogSizeBytes = 2 * 1024 * 1024;
  String? _logFilePath;

  List<LogEntry> get entries => _entries.toList(growable: false);

  String get logFilePath {
    if (_logFilePath != null) return _logFilePath!;
    final appData = Platform.environment['APPDATA'] ??
        Platform.environment['LOCALAPPDATA'] ??
        Directory.systemTemp.path;
    _logFilePath = '$appData${Platform.pathSeparator}mCloudAgent.log';
    return _logFilePath!;
  }

  void configure({int? maxLocalLogSizeMB, String? customLogPath}) {
    if (maxLocalLogSizeMB != null && maxLocalLogSizeMB > 0) {
      _maxLogSizeBytes = maxLocalLogSizeMB * 1024 * 1024;
    }
    if (customLogPath != null && customLogPath.trim().isNotEmpty) {
      _logFilePath = customLogPath.trim();
    }
    rotateIfNeeded();
  }

  void rotateIfNeeded() {
    try {
      final file = File(logFilePath);
      if (!file.existsSync()) return;
      if (file.lengthSync() > _maxLogSizeBytes) {
        final oldFile = File('$logFilePath.old');
        if (oldFile.existsSync()) {
          oldFile.deleteSync();
        }
        file.renameSync(oldFile.path);
        info('Log file rotated (size limit reached)');
      }
    } catch (_) {
      // Non-critical if file is locked externally.
    }
  }

  void info(String message) => _add(LogLevel.info, message);
  void warning(String message) => _add(LogLevel.warning, message);
  void error(String message) => _add(LogLevel.error, message);

  void _add(LogLevel level, String message) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
    );
    _entries.addLast(entry);
    while (_entries.length > maxInMemoryEntries) {
      _entries.removeFirst();
    }

    try {
      File(logFilePath).writeAsStringSync(
        '${entry.formattedLine}${Platform.lineTerminator}',
        mode: FileMode.append,
        flush: false,
      );
    } catch (_) {
      // Ignore transient file append errors.
    }

    notifyListeners();
  }

  void clearInMemory() {
    _entries.clear();
    notifyListeners();
  }
}
