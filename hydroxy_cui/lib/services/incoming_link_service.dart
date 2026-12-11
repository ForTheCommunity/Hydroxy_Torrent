import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:hydroxy_cui/models/models.dart';
import 'package:hydroxy_cui/services/incoming_link_platform.dart' as platform;

/// A magnet URI or `.torrent` file received from the operating system
/// (browser magnet click, file manager double-click, or Android intent).
class IncomingTorrentLink {
  final String? magnetUri;
  final PickedTorrentFile? torrentFile;

  const IncomingTorrentLink.magnet(String uri)
      : magnetUri = uri,
        torrentFile = null;

  const IncomingTorrentLink.file(PickedTorrentFile file)
      : magnetUri = null,
        torrentFile = file;

  bool get isMagnet => magnetUri != null;
  bool get isTorrentFile => torrentFile != null;
}

/// Manages incoming `magnet:` URIs and `.torrent` files delivered by the OS
/// on cold start or while the app is already running.
class IncomingLinkService extends ChangeNotifier {
  IncomingLinkService._();

  static final IncomingLinkService instance = IncomingLinkService._();

  final Queue<IncomingTorrentLink> _pending = Queue<IncomingTorrentLink>();
  bool _initialized = false;

  bool get hasPending => _pending.isNotEmpty;

  IncomingTorrentLink? takeNext() {
    if (_pending.isEmpty) return null;
    return _pending.removeFirst();
  }

  void enqueue(IncomingTorrentLink link) {
    _pending.addLast(link);
    notifyListeners();
  }

  /// Initializes platform link handling and single-instance forwarding.
  ///
  /// Returns `true` if the launch arguments were forwarded to an already
  /// running instance of this app (the caller should exit immediately).
  Future<bool> initialize({
    required String appId,
    List<String> args = const [],
  }) async {
    if (_initialized) return false;
    _initialized = true;
    return platform.initializePlatformIncomingLinks(
      appId: appId,
      args: args,
      onLink: enqueue,
    );
  }
}
