import 'package:flutter/material.dart';

import '../../models/drive_status.dart';
import '../../services/mapper_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/connection_animation_card.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.controller});

  final MapperController controller;

  @override
  Widget build(BuildContext context) {
    final cfg = controller.config;
    final state = controller.driveState;
    final isConnected = state == DriveConnectionState.connected;
    final isConnecting = controller.isConnecting;
    final update = controller.availableUpdate;

    final Color statusColor;
    final IconData statusIcon;
    final String headline;
    final String subline;

    switch (state) {
      case DriveConnectionState.connected:
        statusColor = AppColors.connected;
        statusIcon = Icons.cloud_done_rounded;
        headline = 'Drive Connected';
        subline = cfg.autoMonitor
            ? 'Auto-monitor active • ${cfg.normalizedDriveLetter} online'
            : 'Connected (auto-monitor off)';
      case DriveConnectionState.connecting:
        statusColor = AppColors.accent;
        statusIcon = Icons.sync_rounded;
        headline = 'Connecting Drive...';
        subline = controller.stageDetail;
      case DriveConnectionState.manuallyDisconnected:
        statusColor = AppColors.warning;
        statusIcon = Icons.pause_circle_outline_rounded;
        headline = 'Disconnected';
        subline =
            'Paused manually. Click Connect to mount ${cfg.normalizedDriveLetter}.';
      case DriveConnectionState.disconnected:
        statusColor = AppColors.warning;
        statusIcon = Icons.cloud_off_rounded;
        headline = 'Drive Disconnected';
        subline = cfg.autoMonitor
            ? 'Waiting to reconnect ${cfg.normalizedDriveLetter}...'
            : 'Click Connect to mount ${cfg.normalizedDriveLetter}.';
      case DriveConnectionState.error:
        statusColor = AppColors.error;
        statusIcon = Icons.error_outline_rounded;
        headline = 'Connection Issue';
        subline = controller.lastError ?? 'Could not connect to SharePoint.';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        children: [
          if (update != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.system_update_alt_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Update v${update.version} available',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => controller.installAvailableUpdate(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.bg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Install',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Main Status Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withValues(alpha: 0.42),
                  AppColors.surface,
                ],
              ),
              border: Border.all(
                color: isConnected
                    ? AppColors.connected.withValues(alpha: 0.45)
                    : AppColors.border,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(statusIcon, color: statusColor, size: 25),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headline,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subline,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                // Mapped Drive Target Summary
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        cfg.normalizedDriveLetter,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${cfg.displayName} • ${cfg.normalizedLibrary}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cfg.sharePointHost,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isConnected)
                      IconButton(
                        tooltip: 'Open ${cfg.normalizedDriveLetter} in Explorer',
                        onPressed: () =>
                            controller.driveMapperService.openDriveInExplorer(cfg),
                        icon: const Icon(Icons.folder_open_rounded, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceElevated,
                          foregroundColor: AppColors.accent,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Connection Animation Card (visible during connect & completion)
          ConnectionAnimationCard(
            stage: controller.stage,
            progress: controller.progress,
            detail: controller.stageDetail,
            tenantLabel: cfg.normalizedTenant,
            driveLetter: cfg.normalizedDriveLetter,
            isManualFlow: controller.isManualConnectFlow,
            onCancel:
                isConnecting ? () => controller.cancelConnection() : null,
          ),

          // Primary Connect / Disconnect Action Area
          if (!isConnecting) ...[
            if (isConnected) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () =>
                      controller.driveMapperService.openDriveInExplorer(cfg),
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: Text('Open ${cfg.normalizedDriveLetter} Drive'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => controller.connect(isManual: true),
                      icon: const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Reconnect'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => controller.disconnect(),
                      icon: const Icon(Icons.link_off_rounded, size: 16),
                      label: const Text('Disconnect'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => controller.connect(isManual: true),
                  icon: const Icon(Icons.bolt_rounded, size: 19),
                  label: Text('Connect ${cfg.normalizedDriveLetter} Drive'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
