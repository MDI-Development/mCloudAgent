import 'dart:io';

import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'mapper_controller.dart';

class TrayService with TrayListener, WindowListener {
  TrayService(this._controller);

  final MapperController _controller;

  TrayVisualState? _lastState;
  String? _lastTooltip;
  bool _isExiting = false;

  Future<void> initialize({required bool startMinimized}) async {
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);

    if (!Platform.isWindows) return;

    trayManager.addListener(this);
    await _buildContextMenu();
    await updateVisualState(
      _controller.trayVisualState,
      _controller.trayTooltip,
    );

    _controller.onTrayStateChanged = updateVisualState;
    _controller.onShutdownForUpdate = exitApp;
    _controller.isWindowHiddenToTray = () async {
      return !(await windowManager.isVisible());
    };

    if (startMinimized) {
      await hideToTray();
    }
  }

  Future<void> _buildContextMenu() async {
    final menu = Menu(
      items: [
        MenuItem(key: 'open', label: 'Open mCloud Agent'),
        MenuItem.separator(),
        MenuItem(key: 'connect', label: 'Connect / Reconnect Drive'),
        MenuItem(key: 'disconnect', label: 'Disconnect Drive'),
        MenuItem(key: 'log', label: 'Open Log File'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: 'Exit mCloud Agent'),
      ],
    );
    await trayManager.setContextMenu(menu);
  }

  Future<void> updateVisualState(TrayVisualState state, String tooltip) async {
    if (!Platform.isWindows) return;
    if (_lastState != state) {
      _lastState = state;
      final iconPath = switch (state) {
        TrayVisualState.connected => 'assets/icons/tray_connected.ico',
        TrayVisualState.connecting => 'assets/icons/tray_connecting.ico',
        TrayVisualState.disconnected => 'assets/icons/tray_disconnected.ico',
      };
      await trayManager.setIcon(iconPath);
    }
    if (_lastTooltip != tooltip) {
      _lastTooltip = tooltip;
      await trayManager.setToolTip(tooltip);
    }
  }

  Future<void> toggleWindow() async {
    final visible = await windowManager.isVisible();
    final minimized = await windowManager.isMinimized();
    if (visible && !minimized) {
      final focused = await windowManager.isFocused();
      if (focused) {
        await hideToTray();
        return;
      }
    }
    await showWindow();
  }

  Future<void> showWindow() async {
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    await windowManager.setSkipTaskbar(false);
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> hideToTray() async {
    await windowManager.setSkipTaskbar(true);
    await windowManager.hide();
  }

  Future<void> openLogFile() async {
    final path = _controller.logService.logFilePath;
    if (File(path).existsSync()) {
      await Process.start('notepad.exe', [path], mode: ProcessStartMode.detached);
    }
  }

  Future<void> exitApp() async {
    if (_isExiting) return;
    _isExiting = true;
    _controller.logService.info('===== mCloud Agent exiting by user request =====');
    _controller.dispose();
    await windowManager.setPreventClose(false);
    await trayManager.destroy();
    dispose();
    exit(0);
  }

  @override
  void onTrayIconMouseDown() {
    toggleWindow();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'open':
        showWindow();
      case 'connect':
        showWindow();
        _controller.connect(isManual: true);
      case 'disconnect':
        _controller.disconnect();
      case 'log':
        openLogFile();
      case 'exit':
        exitApp();
    }
  }

  @override
  void onWindowClose() {
    if (!_isExiting) {
      hideToTray();
    }
  }

  @override
  void onWindowMinimize() {
    if (!_isExiting) {
      hideToTray();
    }
  }

  void dispose() {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
  }
}
