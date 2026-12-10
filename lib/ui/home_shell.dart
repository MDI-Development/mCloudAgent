import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../models/drive_status.dart';
import '../../services/mapper_controller.dart';
import '../../services/tray_service.dart';
import '../../theme/app_theme.dart';
import 'views/dashboard_view.dart';
import 'views/settings_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
    required this.trayService,
  });

  final MapperController controller;
  final TrayService trayService;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  bool _showSettings = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final state = ctrl.driveState;
        final dotColor = switch (state) {
          DriveConnectionState.connected => AppColors.connected,
          DriveConnectionState.connecting => AppColors.accent,
          DriveConnectionState.error => AppColors.error,
          _ => AppColors.warning,
        };

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                // Compact Title Bar (46px)
                Container(
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: DragToMoveArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: const Icon(
                                    Icons.cloud_done_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                const Text(
                                  'mCloud Agent',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dotColor,
                                    boxShadow: [
                                      BoxShadow(
                                        color: dotColor.withValues(alpha: 0.6),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Icon-only Settings button
                      IconButton(
                        tooltip: _showSettings ? 'Status' : 'Settings',
                        onPressed: () =>
                            setState(() => _showSettings = !_showSettings),
                        icon: Icon(
                          _showSettings
                              ? Icons.dashboard_rounded
                              : Icons.settings_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      // Minimize to Task Tray (hides from taskbar)
                      IconButton(
                        tooltip: 'Minimize to System Tray',
                        onPressed: () => widget.trayService.hideToTray(),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),

                // Main Content (400x600 compact stack)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _showSettings
                        ? SettingsView(
                            key: const ValueKey('settings'),
                            controller: ctrl,
                            onClose: () =>
                                setState(() => _showSettings = false),
                          )
                        : DashboardView(
                            key: const ValueKey('dashboard'),
                            controller: ctrl,
                          ),
                  ),
                ),

                // Minimal Footer
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'System Tray Agent',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => widget.trayService.openLogFile(),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            'Logs',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => widget.trayService.exitApp(),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            'Quit',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
