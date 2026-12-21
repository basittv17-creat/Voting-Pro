import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Claims the automatic guide at most once for this physical installation.
/// A failure is conservative: the manual guide remains available.
abstract class TutorialLaunchClient {
  Future<bool> claimFreshInstall();
}

class AndroidTutorialLaunchClient implements TutorialLaunchClient {
  const AndroidTutorialLaunchClient();
  static const _channel = MethodChannel('voting_pro/tutorial_launch');
  static bool get supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<bool> claimFreshInstall() async {
    if (!supported) return false;
    try {
      return await _channel
              .invokeMethod<bool>('claimFreshInstall')
              .timeout(const Duration(seconds: 2)) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
