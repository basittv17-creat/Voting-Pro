package com.awasigogera.votingpro

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var updates: VotingProUpdateBridge? = null
    private var faceCentering: FaceCenteringBridge? = null
    private var tutorialLaunch: TutorialLaunchBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Configure the real window after Flutter has initialized its host.
        WindowCompat.enableEdgeToEdge(window)
        val insets = WindowCompat.getInsetsController(window, window.decorView)
        // Voting Pro is dark regardless of the device's light/dark setting.
        insets.isAppearanceLightStatusBars = false
        insets.isAppearanceLightNavigationBars = false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        updates = VotingProUpdateBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        faceCentering = FaceCenteringBridge(flutterEngine.dartExecutor.binaryMessenger)
        tutorialLaunch = TutorialLaunchBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        tutorialLaunch?.close()
        tutorialLaunch = null
        faceCentering?.close()
        faceCentering = null
        updates?.close()
        updates = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
