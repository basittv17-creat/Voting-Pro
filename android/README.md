# Android platform folder

Flutter کے standard Android Gradle files GitHub Actions میں `flutter create . --platforms=android,web` سے generate ہوں گے۔
اس طرح Flutter SDK کے مطابق Gradle wrapper اور Android project files تیار ہوں گی۔
`build/` generated output ہے، اسے repository میں commit نہ کریں۔

After generating Android files, run `python3 scripts/configure_android_edge_to_edge.py` (all Android-generating CI workflows do this). It enables edge-to-edge on the native Flutter activity with AndroidX WindowCompat. Flutter's splash/editor SafeArea widgets keep interactive content outside system bars and display cutouts. Verify on Android 15/16 with both gesture and three-button navigation before release.

The same configuration step adds the release manifest network permissions and the Google Play flexible update bridge from `scripts/android_update/`. Always run it after generating the Android folder. The web editor does not use this Android-only bridge.
