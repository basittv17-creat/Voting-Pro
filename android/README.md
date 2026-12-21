# Android platform folder

Flutter کے standard Android Gradle files GitHub Actions میں `flutter create . --platforms=android,web` سے generate ہوں گے۔
اس طرح Flutter SDK کے مطابق Gradle wrapper اور Android project files تیار ہوں گی۔
`build/` generated output ہے، اسے repository میں commit نہ کریں۔

After generating Android files, run `python3 scripts/configure_android_edge_to_edge.py` (all Android-generating CI workflows do this). It enables edge-to-edge on the native Flutter activity with AndroidX WindowCompat. Flutter's splash/editor SafeArea widgets keep interactive content outside system bars and display cutouts. The host calls the modern WindowCompat API after initialization and uses icon-only system overlay styles; it does not request the deprecated bar color parameters. The Android edge-to-edge CI workflow exercises API 35 and 36 with gesture and three-button navigation before release. Check Play Console after uploading the new AAB because SDK dependencies can still contribute static compatibility recommendations.

The same configuration step adds the release manifest network permissions and the Google Play flexible update bridge from `scripts/android_update/`. Always run it after generating the Android folder. The web editor does not use this Android-only bridge.

Flutter requires `6.0.0+6` in `pubspec.yaml`. The generated Android Gradle file exposes that release as `versionName=6.0` and `versionCode=6`. Rebuilding does not increment the version.


The optional Center Face action uses the bundled Google ML Kit Face Detection SDK (16.1.7). The generated native bridge accepts only a bounded, upright in-memory image, returns normalized face rectangles and does not persist them. Android photo positioning remains manual unless the user requests centering. The web build continues to use manual controls. Before publishing, review the Google Play Data safety declaration against https://developers.google.com/ml-kit/android-data-disclosure and the updated bundled/online privacy policy.
