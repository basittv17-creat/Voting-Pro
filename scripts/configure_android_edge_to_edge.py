#!/usr/bin/env python3
"""Configure every generated Flutter Android host for edge-to-edge and Play updates."""
from pathlib import Path
import re

gradle = Path("android/app/build.gradle.kts")
activity = Path("android/app/src/main/kotlin/com/awasigogera/votingpro/MainActivity.kt")
manifest = Path("android/app/src/main/AndroidManifest.xml")
templates = Path(__file__).resolve().parent / "android_update"

source = gradle.read_text(encoding="utf-8")
for dependency in (
    'implementation("androidx.core:core:1.17.0")',
    'implementation("com.google.android.play:app-update:2.1.0")',
    'implementation("com.google.mlkit:face-detection:16.1.7")',
):
    if dependency in source:
        continue
    anchor = "dependencies {"
    if source.count(anchor) == 1:
        source = source.replace(anchor, anchor + "\n    " + dependency, 1)
    elif anchor not in source:
        source += "\n\ndependencies {\n    " + dependency + "\n}\n"
    else:
        raise SystemExit("Unexpected generated Gradle dependencies blocks")
# Dart requires a three-part semantic version. Preserve the user's exact
# Android display name (6.0) while keeping the numeric build code from pubspec.
version_anchor = "versionName = flutter.versionName"
version_name = 'versionName = if (flutter.versionName == "6.0.0") "6.0" else flutter.versionName'
if version_name not in source:
    if source.count(version_anchor) != 1:
        raise SystemExit("Unexpected generated Gradle versionName field")
    source = source.replace(version_anchor, version_name, 1)
gradle.write_text(source, encoding="utf-8")

native = activity.read_text(encoding="utf-8")
if ("WindowCompat.enableEdgeToEdge(window)" not in native
        and "class MainActivity: FlutterActivity()" not in native
        and "class MainActivity : FlutterActivity()" not in native):
    raise SystemExit("Unexpected generated MainActivity; review Android configuration")
for name in ("MainActivity.kt", "VotingProUpdateBridge.kt", "FaceCenteringBridge.kt", "TutorialLaunchBridge.kt"):
    (activity.parent / name).write_text(
        (templates / name).read_text(encoding="utf-8"), encoding="utf-8"
    )

xml = manifest.read_text(encoding="utf-8")
for permission in ("android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE"):
    if re.search(r'android:name\s*=\s*["\']' + re.escape(permission) + r'["\']', xml):
        continue
    root = re.search(r"<manifest\b[^>]*>", xml)
    if root is None:
        raise SystemExit("Unexpected AndroidManifest.xml format")
    xml = xml[:root.end()] + f'\n    <uses-permission android:name="{permission}" />' + xml[root.end():]
manifest.write_text(xml, encoding="utf-8")

print("Android edge-to-edge, network permissions and Play update host configured")
