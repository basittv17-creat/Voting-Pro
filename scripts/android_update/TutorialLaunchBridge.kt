package com.awasigogera.votingpro

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/** Claims the guide only for a fresh Android install, never an app update. */
class TutorialLaunchBridge(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext
    private val channel = MethodChannel(messenger, "voting_pro/tutorial_launch")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var closed = false

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "claimFreshInstall") {
                result.notImplemented()
            } else if (closed) {
                result.success(false)
            } else {
                worker.execute {
                    val claim = try {
                        @Suppress("DEPRECATION")
                        val info = app.packageManager.getPackageInfo(app.packageName, 0)
                        // Real package install/update metadata also covers users
                        // whose project/preferences have never been saved.
                        val fresh = info.firstInstallTime > 0 &&
                            info.firstInstallTime == info.lastUpdateTime
                        // Excluded from Android backup/restore, and atomic across
                        // simultaneous calls. A dismissed or interrupted tour
                        // must never appear automatically again.
                        fresh && File(app.noBackupFilesDir, "voting_pro_tutorial_seen_v1")
                            .createNewFile()
                    } catch (_: Exception) {
                        false
                    }
                    main.post { if (!closed) result.success(claim) }
                }
            }
        }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
