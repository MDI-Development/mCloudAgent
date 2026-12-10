import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mcloud_mapper/models/drive_status.dart';
import 'package:mcloud_mapper/models/mapper_config.dart';
import 'package:mcloud_mapper/services/config_service.dart';
import 'package:mcloud_mapper/services/drive_mapper_service.dart';
import 'package:mcloud_mapper/services/edge_cdp_auth.dart';
import 'package:mcloud_mapper/services/log_service.dart';
import 'package:mcloud_mapper/services/mapper_controller.dart';
import 'package:mcloud_mapper/services/tray_service.dart';
import 'package:mcloud_mapper/services/update_service.dart';
import 'package:mcloud_mapper/services/win32_bridge.dart';
import 'package:mcloud_mapper/theme/app_theme.dart';
import 'package:mcloud_mapper/ui/home_shell.dart';
import 'package:mcloud_mapper/ui/views/dashboard_view.dart';
import 'package:mcloud_mapper/ui/views/settings_view.dart';
import 'package:mcloud_mapper/ui/widgets/connection_animation_card.dart';

void main() {
  group('MapperConfig & SharePoint WebDAV conversion', () {
    test('normalizes tenant, library URL/path, and builds UNC path', () {
      const cfg = MapperConfig(
        tenantName: 'https://mdiprop.sharepoint.com',
        libraryName: 'https://mdiprop.sharepoint.com/Shared%20Documents/',
        driveLetter: 'z',
      );
      expect(cfg.normalizedTenant, 'mdiprop');
      expect(cfg.normalizedLibrary, 'Shared Documents');
      expect(cfg.normalizedDriveLetter, 'Z:');
      expect(cfg.sharePointHost, 'mdiprop.sharepoint.com');
      expect(cfg.sharePointUrl, 'https://mdiprop.sharepoint.com/Shared Documents');
      expect(
        cfg.webDavUncPath,
        r'\\mdiprop.sharepoint.com@SSL\DavWWWRoot\Shared Documents',
      );
    });

    test('JSON roundtrip preserves simplified settings', () {
      const original = MapperConfig(
        tenantName: 'contoso',
        libraryName: 'Sites/Ops/Shared Documents',
        driveLetter: 'M:',
        autoMonitor: false,
        startWithWindows: true,
        githubRepo: 'https://github.com/williamisom/mCloudAgent',
        updateCadence: UpdateCheckCadence.every6Hours,
        updateAction: UpdateCheckAction.installAutomatically,
      );

      final decoded = MapperConfig.fromJson(original.toJson());
      expect(decoded.tenantName, 'contoso');
      expect(decoded.libraryName, 'Sites/Ops/Shared Documents');
      expect(decoded.driveLetter, 'M:');
      expect(decoded.autoMonitor, isFalse);
      expect(decoded.startWithWindows, isTrue);
      expect(decoded.normalizedGithubRepo, 'williamisom/mCloudAgent');
      expect(decoded.updateCadence, UpdateCheckCadence.every6Hours);
      expect(decoded.updateAction, UpdateCheckAction.installAutomatically);
      expect(UpdateService.isNewerVersion('v1.0.2', '1.0.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0.1', '1.0.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.0.0', '1.0.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('1.0.0', '1.0.0.0'), isFalse);
    });

    test('urlToWebDavPath converts SharePoint library URL cleanly', () {
      final log = LogService();
      final win32 = Win32Bridge();
      final mapper = DriveMapperService(log, win32);

      expect(
        mapper.urlToWebDavPath(
          'https://mdiprop.sharepoint.com/Shared%20Documents/Forms/AllItems.aspx',
        ),
        r'\\mdiprop.sharepoint.com@SSL\DavWWWRoot\Shared Documents',
      );
    });
  });

  group('400x600 UI & Connection Animation', () {
    testWidgets('ConnectionAnimationCard renders cleanly inside 400px width',
        (tester) async {
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(18),
              child: ConnectionAnimationCard(
                stage: ConnectionStage.authenticatingEdge,
                progress: 0.42,
                detail: 'Authenticating with Microsoft 365...',
                tenantLabel: 'mdiprop',
                driveLetter: 'Z:',
                isManualFlow: true,
                onCancel: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Cloud Auth'), findsOneWidget);
      expect(find.text('42%'), findsOneWidget);
    });

    testWidgets('DashboardView and SettingsView render inside 400x600 without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final log = LogService();
      final win32 = Win32Bridge();
      final controller = MapperController(
        logService: log,
        win32Bridge: win32,
        configService: ConfigService(win32),
        authService: EdgeCdpAuthService(log, win32),
        driveMapperService: DriveMapperService(log, win32),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(),
          home: Scaffold(
            body: DashboardView(controller: controller),
          ),
        ),
      );

      expect(find.text('Drive Disconnected'), findsOneWidget);
      expect(find.text('Connect Z: Drive'), findsOneWidget);
      expect(find.text('Edge Sign-In Ready'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(),
          home: Scaffold(
            body: SettingsView(
              controller: controller,
              onClose: () {},
            ),
          ),
        ),
      );

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('SharePoint Tenant Name'), findsOneWidget);
      expect(find.text('Library / Folder Path'), findsOneWidget);
      expect(find.text('Drive Label'), findsOneWidget);
      expect(find.text('Auto Updates'), findsOneWidget);
      expect(find.text('GitHub Repository'), findsOneWidget);
      expect(find.text('Save & Connect'), findsOneWidget);
    });

    testWidgets('HomeShell fits 400x600 and toggles Settings via icon button',
        (tester) async {
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final log = LogService();
      final win32 = Win32Bridge();
      final controller = MapperController(
        logService: log,
        win32Bridge: win32,
        configService: ConfigService(win32),
        authService: EdgeCdpAuthService(log, win32),
        driveMapperService: DriveMapperService(log, win32),
      );
      final tray = TrayService(controller);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(),
          home: HomeShell(controller: controller, trayService: tray),
        ),
      );

      expect(find.text('mCloud Agent'), findsOneWidget);
      expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings_rounded));
      await tester.pumpAndSettle();

      expect(find.text('SharePoint Tenant Name'), findsOneWidget);
      expect(find.text('Library / Folder Path'), findsOneWidget);
    });
  });
}
