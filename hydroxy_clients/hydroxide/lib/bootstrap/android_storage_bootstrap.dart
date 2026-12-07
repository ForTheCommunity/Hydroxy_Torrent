import 'dart:io';

import 'package:hydroxy_torrent/backend/android_storage_channel.dart';

/// Result of checking whether Android storage permissions and storage roots
/// (`Internal Storage` + optional `External Storage` SD card) are ready to launch.
class AndroidBootstrapStatus {
  final bool isReady;
  final bool hasAllFilesAccess;
  final String? rootDir;
  final String? downloadDir;
  final String? externalRootDir;
  final String? safTreeUri;
  final String? missingRootWarning;

  const AndroidBootstrapStatus({
    required this.isReady,
    required this.hasAllFilesAccess,
    this.rootDir,
    this.downloadDir,
    this.externalRootDir,
    this.safTreeUri,
    this.missingRootWarning,
  });
}

/// Evaluates saved Android dual-storage state before starting the Rust engine.
///
/// - Primary root (`Internal Storage`) stores config, state, logs, and internal downloads.
/// - Optional secondary root (`External Storage`) points to an SD card (direct POSIX on
///   Android 11+ or SAF `saf://...` on Android 6–10 / restricted OEMs).
/// - If a previously configured SD card is ejected, Hydroxide still launches cleanly with
///   `Internal Storage` rather than locking the user out.
Future<AndroidBootstrapStatus> checkAndroidStorageBootstrap() async {
  final hasAccess = await AndroidStorageChannel.hasAllFilesAccess();
  final savedRoot = await AndroidStorageChannel.loadSavedRootPath();
  final savedExternal = await AndroidStorageChannel.loadSavedExternalRootPath();
  final savedSafTree = await AndroidStorageChannel.loadSavedSafTreeUri();

  if (!hasAccess || savedRoot == null) {
    return AndroidBootstrapStatus(
      isReady: false,
      hasAllFilesAccess: hasAccess,
    );
  }

  if (!await Directory(savedRoot).exists()) {
    return AndroidBootstrapStatus(
      isReady: false,
      hasAllFilesAccess: hasAccess,
      missingRootWarning: savedRoot,
    );
  }

  // Validate optional External Storage (SD Card).
  String? activeExternal;
  String? activeSafTree;

  if (savedExternal != null && savedExternal.isNotEmpty) {
    if (savedExternal.startsWith('saf://')) {
      if (savedSafTree != null &&
          await AndroidStorageChannel.hasSafTreePermission(savedSafTree)) {
        activeExternal = savedExternal;
        activeSafTree = savedSafTree;
      }
    } else if (await Directory(savedExternal).exists()) {
      activeExternal = savedExternal;
    }
  } else {
    // Auto-enable direct POSIX SD card if inserted on Android 11+.
    final roots = await AndroidStorageChannel.getStorageRoots();
    if (roots.sdCardRootWritable && roots.sdCardRoot != null) {
      try {
        await Directory(roots.sdCardRoot!).create(recursive: true);
        activeExternal = roots.sdCardRoot!;
      } catch (_) {}
    }
  }

  return AndroidBootstrapStatus(
    isReady: true,
    hasAllFilesAccess: hasAccess,
    rootDir: savedRoot,
    downloadDir: '$savedRoot/downloads',
    externalRootDir: activeExternal,
    safTreeUri: activeSafTree,
  );
}
