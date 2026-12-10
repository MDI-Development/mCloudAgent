import 'package:flutter/material.dart';

import '../../models/mapper_config.dart';
import '../../services/mapper_controller.dart';
import '../../theme/app_theme.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    super.key,
    required this.controller,
    required this.onClose,
  });

  final MapperController controller;
  final VoidCallback onClose;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _tenantCtrl;
  late final TextEditingController _libraryCtrl;
  late final TextEditingController _labelCtrl;
  late final TextEditingController _repoCtrl;
  late String _driveLetter;
  late bool _startWithWindows;
  late bool _autoMonitor;
  late UpdateCheckCadence _updateCadence;
  late UpdateCheckAction _updateAction;

  static const List<String> _driveLetters = [
    'Z:', 'Y:', 'X:', 'W:', 'V:', 'U:', 'T:', 'S:', 'R:', 'Q:', 'P:', 'M:',
  ];

  @override
  void initState() {
    super.initState();
    final cfg = widget.controller.config;
    _tenantCtrl = TextEditingController(text: cfg.tenantName);
    _libraryCtrl = TextEditingController(text: cfg.libraryName);
    _labelCtrl = TextEditingController(text: cfg.displayName);
    _repoCtrl = TextEditingController(text: cfg.githubRepo);
    _driveLetter = _driveLetters.contains(cfg.normalizedDriveLetter)
        ? cfg.normalizedDriveLetter
        : 'Z:';
    _startWithWindows = cfg.startWithWindows;
    _autoMonitor = cfg.autoMonitor;
    _updateCadence = cfg.updateCadence;
    _updateAction = cfg.updateAction;
  }

  @override
  void dispose() {
    _tenantCtrl.dispose();
    _libraryCtrl.dispose();
    _labelCtrl.dispose();
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndConnect() async {
    await widget.controller.updateSettings(
      tenantName: _tenantCtrl.text,
      libraryName: _libraryCtrl.text,
      driveLetter: _driveLetter,
      displayName: _labelCtrl.text,
      startWithWindows: _startWithWindows,
      autoMonitor: _autoMonitor,
      githubRepo: _repoCtrl.text,
      updateCadence: _updateCadence,
      updateAction: _updateAction,
      reconnectNow: true,
    );
    widget.onClose();
  }

  Future<void> _saveAndCheckUpdate() async {
    await widget.controller.updateSettings(
      tenantName: _tenantCtrl.text,
      libraryName: _libraryCtrl.text,
      driveLetter: _driveLetter,
      displayName: _labelCtrl.text,
      startWithWindows: _startWithWindows,
      autoMonitor: _autoMonitor,
      githubRepo: _repoCtrl.text,
      updateCadence: _updateCadence,
      updateAction: _updateAction,
      reconnectNow: false,
    );
    await widget.controller.checkForUpdates(userInitiated: true);
  }

  @override
  Widget build(BuildContext context) {
    final previewTenant = _tenantCtrl.text.trim().isEmpty
        ? 'tenant'
        : _tenantCtrl.text
            .trim()
            .toLowerCase()
            .replaceAll('.sharepoint.com', '');
    final previewLib = _libraryCtrl.text.trim().isEmpty
        ? 'Shared Documents'
        : _libraryCtrl.text.trim().replaceAll(r'\', '/');

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to Status',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _tenantCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'SharePoint Tenant Name',
                                  hintText: 'e.g. mdiprop',
                                ),
                              ),
                              const SizedBox(height: 11),
                              TextField(
                                controller: _libraryCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Library / Folder Path',
                                  hintText: 'e.g. Shared Documents',
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.bg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  'https://$previewTenant.sharepoint.com/$previewLib',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 11),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 104,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _driveLetter,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Drive Letter',
                                      ),
                                      items: _driveLetters
                                          .map(
                                            (l) => DropdownMenuItem(
                                              value: l,
                                              child: Text(l),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _driveLetter = v);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _labelCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Drive Label',
                                        hintText: 'mCloud',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Auto-keep drive mapped',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                                value: _autoMonitor,
                                onChanged: (v) =>
                                    setState(() => _autoMonitor = v),
                              ),
                              SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Start with Windows',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                                value: _startWithWindows,
                                onChanged: (v) =>
                                    setState(() => _startWithWindows = v),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Auto Updates',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _repoCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'GitHub Repository',
                                  hintText: 'owner/mCloudAgent',
                                ),
                              ),
                              const SizedBox(height: 11),
                              DropdownButtonFormField<UpdateCheckCadence>(
                                initialValue: _updateCadence,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Check Cadence',
                                ),
                                items: UpdateCheckCadence.values
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(
                                          c.label,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _updateCadence = v);
                                  }
                                },
                              ),
                              const SizedBox(height: 11),
                              DropdownButtonFormField<UpdateCheckAction>(
                                initialValue: _updateAction,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'When Update Found',
                                ),
                                items: UpdateCheckAction.values
                                    .map(
                                      (a) => DropdownMenuItem(
                                        value: a,
                                        child: Text(
                                          a.label,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _updateAction = v);
                                  }
                                },
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ctrl.updateStatusMessage ??
                                          'Current version: v${MapperConfig.appVersion}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: ctrl.isCheckingUpdate
                                        ? null
                                        : _saveAndCheckUpdate,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.accent,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      ctrl.isCheckingUpdate
                                          ? 'Checking...'
                                          : 'Check Now',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onClose,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _saveAndConnect,
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Save & Connect'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
