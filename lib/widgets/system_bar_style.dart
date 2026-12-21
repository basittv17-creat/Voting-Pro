import 'package:flutter/material.dart' show Brightness;
import 'package:flutter/services.dart';

/// Keep icons readable on the dark editor without supplying the deprecated
/// Android status/navigation bar color or divider parameters. AndroidX owns the
/// edge-to-edge window and its platform-specific system bar backgrounds.
const votingProSystemBarStyle = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);
