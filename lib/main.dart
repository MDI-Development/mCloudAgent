import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'services/config_service.dart';
import 'services/drive_mapper_service.dart';
import 'services/edge_cdp_auth.dart';
import 'services/log_service.dart';
import 'services/mapper_controller.dart';
import 'services/tray_service.dart';
import 'services/win32_bridge.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  final startMinimized = args.contains('--minimized');

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    final windowOptions = WindowOptions(
      size: const Size(400, 600),
      minimumSize: const Size(400, 600),
      maximumSize: const Size(400, 600),
      center: true,
      backgroundColor: AppColors.bg,
      skipTaskbar: startMinimized,
      titleBarStyle: TitleBarStyle.hidden,
      title: 'mCloud Agent',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setResizable(false);
      if (!startMinimized) {
        await windowManager.setSkipTaskbar(false);
        await windowManager.show();
        await windowManager.focus();
      } else {
        await windowManager.setSkipTaskbar(true);
        await windowManager.hide();
      }
    });
  }

  final logService = LogService();
  final win32Bridge = Win32Bridge();
  final configService = ConfigService(win32Bridge);
  final authService = EdgeCdpAuthService(logService, win32Bridge);
  final driveMapperService = DriveMapperService(logService, win32Bridge);

  final controller = MapperController(
    logService: logService,
    win32Bridge: win32Bridge,
    configService: configService,
    authService: authService,
    driveMapperService: driveMapperService,
  );

  final trayService = TrayService(controller);

  runApp(
    MCloudAgentApp(
      controller: controller,
      trayService: trayService,
      startMinimized: startMinimized,
    ),
  );
}

class MCloudAgentApp extends StatefulWidget {
  const MCloudAgentApp({
    super.key,
    required this.controller,
    required this.trayService,
    required this.startMinimized,
  });

  final MapperController controller;
  final TrayService trayService;
  final bool startMinimized;

  @override
  State<MCloudAgentApp> createState() => _MCloudAgentAppState();
}

class _MCloudAgentAppState extends State<MCloudAgentApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.trayService.initialize(
        startMinimized: widget.startMinimized,
      );
      unawaited(widget.controller.initialize());
    });
  }

  @override
  void dispose() {
    widget.trayService.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'mCloud Agent',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: HomeShell(
        controller: widget.controller,
        trayService: widget.trayService,
      ),
    );
  }
}
