#!/usr/bin/env python3
"""Configure generated Flutter Android hosts for consistent edge-to-edge."""
from pathlib import Path

gradle = Path("android/app/build.gradle.kts")
activity = Path("android/app/src/main/kotlin/com/awasigogera/votingpro/MainActivity.kt")
source = gradle.read_text()
dependency = 'implementation("androidx.core:core:1.17.0")'
if dependency not in source:
    # Flutter generates a Kotlin Gradle file. Append to an existing dependency
    # block or create one when the default template has none.
    anchor = "dependencies {"
    if source.count(anchor) == 1:
        source = source.replace(anchor, anchor + "\n    " + dependency, 1)
    elif anchor not in source:
        source += "\n\ndependencies {\n    " + dependency + "\n}\n"
    else:
        raise SystemExit("Unexpected generated Gradle dependencies blocks")
    gradle.write_text(source)

native = activity.read_text()
if "WindowCompat.enableEdgeToEdge(window)" not in native:
    if "class MainActivity: FlutterActivity()" not in native and "class MainActivity : FlutterActivity()" not in native:
        raise SystemExit("Unexpected generated MainActivity; review edge-to-edge configuration")
    activity.write_text("""package com.awasigogera.votingpro

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.enableEdgeToEdge(window)
        super.onCreate(savedInstanceState)
    }
}
""")
print("Android edge-to-edge host configured")
