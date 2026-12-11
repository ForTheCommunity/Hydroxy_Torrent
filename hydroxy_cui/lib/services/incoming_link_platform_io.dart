import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hydroxy_cui/models/models.dart';
import 'package:hydroxy_cui/services/incoming_link_service.dart';

const MethodChannel _androidChannel = MethodChannel('hydroxy/incoming_links');
ServerSocket? _ipcServer;

Future<bool> initializePlatformIncomingLinks({
  required String appId,
  required List<String> args,
  required void Function(IncomingTorrentLink link) onLink,
}) async {
  if (Platform.isAndroid) {
    await _initAndroid(onLink);
    return false;
  }

  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    return _initDesktop(appId: appId, args: args, onLink: onLink);
  }

  return false;
}

Future<void> _initAndroid(
  void Function(IncomingTorrentLink link) onLink,
) async {
  _androidChannel.setMethodCallHandler((call) async {
    if (call.method == 'onIncomingLink') {
      _handleAndroidPayload(call.arguments, onLink);
    }
  });

  try {
    final initial = await _androidChannel.invokeMethod<dynamic>('getInitialLink');
    if (initial != null) {
      _handleAndroidPayload(initial, onLink);
    }
  } catch (e) {
    debugPrint('[IncomingLinks] Android getInitialLink error: $e');
  }
}

void _handleAndroidPayload(
  dynamic payload,
  void Function(IncomingTorrentLink link) onLink,
) {
  if (payload is! Map) return;
  final type = payload['type']?.toString();
  if (type == 'magnet') {
    final uri = payload['uri']?.toString().trim();
    if (uri != null && uri.isNotEmpty) {
      onLink(IncomingTorrentLink.magnet(uri));
    }
  } else if (type == 'torrent') {
    final fileName = payload['fileName']?.toString() ?? 'added.torrent';
    final rawBytes = payload['bytes'];
    if (rawBytes is Uint8List && rawBytes.isNotEmpty) {
      onLink(
        IncomingTorrentLink.file(
          PickedTorrentFile(fileName: fileName, bytes: rawBytes),
        ),
      );
    }
  }
}

File _resolveIpcPortFile(String appId) {
  final fileName = '${appId}_ipc.port';
  if (Platform.isLinux) {
    final runtimeDir = Platform.environment['XDG_RUNTIME_DIR']?.trim();
    if (runtimeDir != null && runtimeDir.isNotEmpty) {
      final flatpakId = Platform.environment['FLATPAK_ID']?.trim();
      if (flatpakId != null && flatpakId.isNotEmpty) {
        return File('$runtimeDir/app/$flatpakId/$fileName');
      }
      return File('$runtimeDir/$fileName');
    }
  }
  return File('${Directory.systemTemp.path}${Platform.pathSeparator}$fileName');
}

Future<bool> _initDesktop({
  required String appId,
  required List<String> args,
  required void Function(IncomingTorrentLink link) onLink,
}) async {
  final portFile = _resolveIpcPortFile(appId);

  // If another instance is already running, forward args to it and exit.
  if (await _tryForwardToRunningInstance(portFile, appId, args)) {
    exit(0);
  }

  // Otherwise, start our local IPC server so future invocations forward here.
  if (_ipcServer == null) {
    try {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      _ipcServer = server;
      await portFile.parent.create(recursive: true);
      await portFile.writeAsString(server.port.toString(), flush: true);

      server.listen((socket) {
        _handleIpcClient(socket, appId, onLink);
      });
    } catch (e) {
      debugPrint('[IncomingLinks] Failed to start desktop IPC server: $e');
    }
  }

  // Process any args passed to this primary instance on cold start.
  await _processDesktopArgs(args, onLink);
  return false;
}

Future<bool> _tryForwardToRunningInstance(
  File portFile,
  String appId,
  List<String> args,
) async {
  try {
    if (!await portFile.exists()) return false;
    final portStr = (await portFile.readAsString()).trim();
    final port = int.tryParse(portStr);
    if (port == null || port <= 0) return false;

    final socket = await Socket.connect(
      InternetAddress.loopbackIPv4,
      port,
      timeout: const Duration(milliseconds: 300),
    );
    try {
      final payload = jsonEncode({'appId': appId, 'args': args});
      socket.writeln(payload);
      await socket.flush();

      final response = await utf8.decoder
          .bind(socket)
          .transform(const LineSplitter())
          .first
          .timeout(const Duration(milliseconds: 500));
      return response.trim() == 'OK';
    } finally {
      socket.destroy();
    }
  } catch (_) {
    // Stale port file or previous instance closed.
    return false;
  }
}

void _handleIpcClient(
  Socket socket,
  String expectedAppId,
  void Function(IncomingTorrentLink link) onLink,
) {
  utf8.decoder
      .bind(socket)
      .transform(const LineSplitter())
      .first
      .timeout(const Duration(seconds: 2))
      .then((line) async {
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map && decoded['appId'] == expectedAppId) {
            final rawArgs = decoded['args'];
            final args = rawArgs is List
                ? rawArgs.map((e) => e.toString()).toList()
                : const <String>[];
            socket.writeln('OK');
            await socket.flush();
            await _processDesktopArgs(args, onLink);
          }
        } catch (e) {
          debugPrint('[IncomingLinks] Failed to parse IPC message: $e');
        } finally {
          socket.destroy();
        }
      })
      .catchError((_) {
        socket.destroy();
      });
}

Future<void> _processDesktopArgs(
  List<String> args,
  void Function(IncomingTorrentLink link) onLink,
) async {
  for (final rawArg in args) {
    final arg = rawArg.trim();
    if (arg.isEmpty || arg.startsWith('-')) continue;

    if (arg.toLowerCase().startsWith('magnet:')) {
      onLink(IncomingTorrentLink.magnet(arg));
      continue;
    }

    String filePath = arg;
    if (arg.toLowerCase().startsWith('file://')) {
      try {
        filePath = Uri.parse(arg).toFilePath();
      } catch (_) {
        continue;
      }
    }

    try {
      final file = File(filePath);
      if (await file.exists()) {
        final fileName = file.uri.pathSegments.isNotEmpty
            ? file.uri.pathSegments.last
            : filePath.split(RegExp(r'[\\/]')).last;
        if (fileName.toLowerCase().endsWith('.torrent')) {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) {
            onLink(
              IncomingTorrentLink.file(
                PickedTorrentFile(fileName: fileName, bytes: bytes),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[IncomingLinks] Failed to read torrent file "$filePath": $e');
    }
  }
}
