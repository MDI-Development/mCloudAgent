import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:mcloud_updater/updater_core.dart';
import 'package:test/test.dart';

void main() {
  group('Version & Repo helpers', () {
    test('normalizes repo slugs from URLs or owner/repo', () {
      expect(
        normalizeRepoSlug('https://github.com/williamisom/mCloudAgent/'),
        'williamisom/mCloudAgent',
      );
      expect(
        normalizeRepoSlug('https://github.com/williamisom/mCloudAgent.git'),
        'williamisom/mCloudAgent',
      );
      expect(
        normalizeRepoSlug('williamisom/mCloudAgent'),
        'williamisom/mCloudAgent',
      );
    });

    test('compares semver correctly with or without v prefix', () {
      expect(isNewerVersion('v1.0.0.1', '1.0.0.0'), isTrue);
      expect(isNewerVersion('v1.0.1', '1.0.0.0'), isTrue);
      expect(isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(isNewerVersion('2.0.0', '1.9.9'), isTrue);
      expect(isNewerVersion('v1.0.0.0', '1.0.0.0'), isFalse);
      expect(isNewerVersion('1.0.0', '1.0.0.0'), isFalse);
      expect(isNewerVersion('1.0.0', '1.0.1'), isFalse);
    });

    test('selectBestWindowsAsset prefers Windows zip over exe', () {
      const assets = [
        GitHubReleaseAsset(
          name: 'mCloudAgent-Setup.exe',
          downloadUrl: 'https://example.com/setup.exe',
          size: 100,
        ),
        GitHubReleaseAsset(
          name: 'mCloudAgent-windows-x64.zip',
          downloadUrl: 'https://example.com/win.zip',
          size: 200,
        ),
      ];
      final chosen = selectBestWindowsAsset(assets);
      expect(chosen?.name, 'mCloudAgent-windows-x64.zip');
    });

    test('extractAndInstallZip unwraps top-level folder and overlays files',
        () async {
      final tmp = Directory.systemTemp.createTempSync('mcloud_zip_test_');
      try {
        final srcRoot = Directory('${tmp.path}\\src\\Release')
          ..createSync(recursive: true);
        File('${srcRoot.path}\\mCloudAgent.exe')
            .writeAsStringSync('new-exe-bytes');
        Directory('${srcRoot.path}\\data').createSync();
        File('${srcRoot.path}\\data\\asset.txt').writeAsStringSync('v2');

        final zipPath = '${tmp.path}\\release.zip';
        final encoder = ZipFileEncoder();
        encoder.create(zipPath);
        await encoder.addDirectory(srcRoot);
        await encoder.close();

        final targetDir = Directory('${tmp.path}\\installed')..createSync();
        File('${targetDir.path}\\mCloudAgent.exe').writeAsStringSync('old');

        await extractAndInstallZip(
          zipFile: File(zipPath),
          targetDir: targetDir,
          stagingDir: Directory('${tmp.path}\\staging'),
        );

        expect(
          File('${targetDir.path}\\mCloudAgent.exe').readAsStringSync(),
          'new-exe-bytes',
        );
        expect(
          File('${targetDir.path}\\data\\asset.txt').readAsStringSync(),
          'v2',
        );
      } finally {
        tmp.deleteSync(recursive: true);
      }
    });
  });
}
