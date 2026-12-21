import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum PlayUpdateStatus {
  unknown,
  current,
  available,
  storeOnly,
  pending,
  downloading,
  downloaded,
  installing,
  failed,
  canceled,
}

class PlayUpdateInfo {
  const PlayUpdateInfo(this.status, [this.versionCode]);

  factory PlayUpdateInfo.fromMap(Map<Object?, Object?>? data) {
    final raw = data?['status'];
    final version = data?['versionCode'];
    return PlayUpdateInfo(
      PlayUpdateStatus.values.firstWhere(
        (value) => value.name == raw,
        orElse: () => PlayUpdateStatus.unknown,
      ),
      version is int && version > 0 ? version : null,
    );
  }

  final PlayUpdateStatus status;
  final int? versionCode;

  bool get visible =>
      status != PlayUpdateStatus.unknown &&
      status != PlayUpdateStatus.current;

  bool get inProgress =>
      status == PlayUpdateStatus.pending ||
      status == PlayUpdateStatus.downloading ||
      status == PlayUpdateStatus.installing;
}

/// Android host interface. No Firebase, external updater or APK installation.
abstract class PlayUpdateClient {
  Stream<PlayUpdateInfo> get events;
  Future<PlayUpdateInfo> check();
  Future<PlayUpdateInfo> start();
  Future<void> complete();
  Future<void> openStore();
}

class AndroidPlayUpdateClient implements PlayUpdateClient {
  static const _channel = MethodChannel('voting_pro/play_update');
  static final _events = const EventChannel('voting_pro/play_update_events')
      .receiveBroadcastStream()
      .map((event) => PlayUpdateInfo.fromMap(event as Map<Object?, Object?>?));

  @override
  Stream<PlayUpdateInfo> get events => _events;

  Future<PlayUpdateInfo> _info(String method) async => PlayUpdateInfo.fromMap(
        await _channel.invokeMapMethod<Object?, Object?>(method),
      );

  @override
  Future<PlayUpdateInfo> check() => _info('check');

  @override
  Future<PlayUpdateInfo> start() => _info('start');

  @override
  Future<void> complete() => _channel.invokeMethod<void>('complete');

  @override
  Future<void> openStore() => _channel.invokeMethod<void>('openStore');
}

/// Update status is separate from the poster and its saved project.
class PlayUpdateController extends ChangeNotifier {
  PlayUpdateController(this.client) {
    _subscription = client.events.listen((event) {
      if (_disposed) return;
      _eventRevision++;
      _apply(event);
    }, onError: (Object _) {
      // Unsupported/sideloaded/offline devices must keep working normally.
    });
  }

  final PlayUpdateClient client;
  late final StreamSubscription<PlayUpdateInfo> _subscription;
  PlayUpdateInfo info = const PlayUpdateInfo(PlayUpdateStatus.unknown);
  bool minimized = false;
  bool acting = false;
  bool _disposed = false;
  int _eventRevision = 0;
  Future<PlayUpdateInfo>? _checking;

  void _apply(PlayUpdateInfo next) {
    if (_disposed) return;
    final previous = info.versionCode;
    if ((!info.visible && next.visible) ||
        (next.versionCode != null && previous != null &&
            next.versionCode != previous)) {
      minimized = false;
    }
    if (next.status == PlayUpdateStatus.downloaded &&
        info.status != PlayUpdateStatus.downloaded) {
      minimized = false;
    }
    info = PlayUpdateInfo(
      next.status,
      next.visible ? next.versionCode ?? previous : null,
    );
    notifyListeners();
  }

  void setMinimized(bool value) {
    if (_disposed || minimized == value) return;
    minimized = value;
    notifyListeners();
  }

  Future<PlayUpdateInfo> check() {
    if (_disposed) return Future.value(info);
    if (acting) return Future.value(info);
    return _checking ??= _check();
  }

  Future<PlayUpdateInfo> _check() async {
    final revision = _eventRevision;
    try {
      final next = await client.check().timeout(const Duration(seconds: 12));
      if (!_disposed && revision == _eventRevision) _apply(next);
      return info;
    } catch (_) {
      // A transient network error must not erase a confirmed downloaded update.
      if (!_disposed && revision == _eventRevision && !info.visible) {
        _apply(const PlayUpdateInfo(PlayUpdateStatus.unknown));
      }
      return const PlayUpdateInfo(PlayUpdateStatus.unknown);
    } finally {
      _checking = null;
    }
  }

  Future<PlayUpdateInfo> start() async {
    if (_disposed || acting) return info;
    acting = true;
    notifyListeners();
    final revision = ++_eventRevision;
    try {
      final next = await client.start();
      if (!_disposed && revision == _eventRevision) _apply(next);
      return info;
    } catch (_) {
      if (!_disposed && revision == _eventRevision) {
        _apply(const PlayUpdateInfo(PlayUpdateStatus.failed));
      }
      return info;
    } finally {
      acting = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> complete() async {
    if (_disposed || acting || info.status != PlayUpdateStatus.downloaded) {
      return false;
    }
    acting = true;
    ++_eventRevision;
    notifyListeners();
    try {
      // Caller must first flush the existing poster autosave.
      await client.complete();
      if (!_disposed) {
        _apply(const PlayUpdateInfo(PlayUpdateStatus.installing));
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      acting = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
