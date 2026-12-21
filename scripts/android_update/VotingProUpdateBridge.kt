package com.awasigogera.votingpro

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Uses only the Play Store's official flexible update flow; no APK downloads. */
class VotingProUpdateBridge(
    private val activity: Activity,
    messenger: BinaryMessenger
) {
    private val manager by lazy { AppUpdateManagerFactory.create(activity.applicationContext) }
    private val methods = MethodChannel(messenger, "voting_pro/play_update")
    private val events = EventChannel(messenger, "voting_pro/play_update_events")
    private var sink: EventChannel.EventSink? = null
    private var listening = false
    private var starting = false
    private var completing = false
    private val options = AppUpdateOptions.defaultOptions(AppUpdateType.FLEXIBLE)
    private val listener = InstallStateUpdatedListener { state ->
        val status = installState(state.installStatus())
        if (status != null) {
            sink?.success(mapOf("status" to status))
        }
    }

    init {
        methods.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "check" -> manager.appUpdateInfo
                        .addOnSuccessListener { result.success(infoState(it)) }
                        .addOnFailureListener { result.error("CHECK_FAILED", null, null) }
                    "start" -> start(result)
                    "complete" -> complete(result)
                    "openStore" -> openStore(result)
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("PLAY_UPDATE_UNAVAILABLE", null, null)
            }
        }
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink?) {
                sink = eventSink
                try {
                    if (!listening) {
                        manager.registerListener(listener)
                        listening = true
                    }
                } catch (_: Exception) {
                    // Checking on foreground/resume still works without a listener.
                }
            }
            override fun onCancel(arguments: Any?) {
                stopListening()
            }
        })
    }

    private fun installState(status: Int): String? = when (status) {
        InstallStatus.PENDING -> "pending"
        InstallStatus.DOWNLOADING -> "downloading"
        InstallStatus.DOWNLOADED -> "downloaded"
        InstallStatus.INSTALLING -> "installing"
        InstallStatus.INSTALLED -> "current"
        InstallStatus.FAILED -> "failed"
        InstallStatus.CANCELED -> "canceled"
        else -> null
    }

    private fun infoState(info: AppUpdateInfo): Map<String, Any> {
        val active = installState(info.installStatus())
        val status = when {
            active in listOf("pending", "downloading", "downloaded", "installing") -> active!!
            info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE ->
                if (info.isUpdateTypeAllowed(options)) "available" else "storeOnly"
            info.updateAvailability() == UpdateAvailability.UPDATE_NOT_AVAILABLE -> "current"
            else -> "unknown"
        }
        return mapOf("status" to status, "versionCode" to info.availableVersionCode())
    }

    private fun start(result: MethodChannel.Result) {
        if (starting || completing) {
            result.error("UPDATE_BUSY", null, null)
            return
        }
        starting = true
        try {
            // Every consent attempt requires fresh AppUpdateInfo.
            manager.appUpdateInfo.addOnSuccessListener { info ->
                try {
                    val state = infoState(info)
                    if (state["status"] != "available") {
                        starting = false
                        result.success(state)
                    } else {
                        // Google Play presents its own optional consent UI.
                        manager.startUpdateFlow(info, activity, options)
                            .addOnSuccessListener { code ->
                                starting = false
                                val status = when (code) {
                                    Activity.RESULT_OK -> "pending"
                                    Activity.RESULT_CANCELED -> "available"
                                    else -> "failed"
                                }
                                result.success(mapOf("status" to status,
                                    "versionCode" to info.availableVersionCode()))
                            }
                            .addOnFailureListener {
                                starting = false
                                result.error("START_FAILED", null, null)
                            }
                    }
                } catch (_: Exception) {
                    starting = false
                    result.error("START_FAILED", null, null)
                }
            }.addOnFailureListener {
                starting = false
                result.error("CHECK_FAILED", null, null)
            }
        } catch (_: Exception) {
            starting = false
            result.error("START_FAILED", null, null)
        }
    }

    private fun complete(result: MethodChannel.Result) {
        if (completing || starting) {
            result.error("UPDATE_BUSY", null, null)
            return
        }
        completing = true
        try {
            manager.appUpdateInfo.addOnSuccessListener { info ->
                if (info.installStatus() != InstallStatus.DOWNLOADED) {
                    completing = false
                    result.error("UPDATE_NOT_READY", null, null)
                } else {
                    try {
                        manager.completeUpdate()
                            .addOnSuccessListener {
                                completing = false
                                result.success(null)
                            }
                            .addOnFailureListener {
                                completing = false
                                result.error("COMPLETE_FAILED", null, null)
                            }
                    } catch (_: Exception) {
                        completing = false
                        result.error("COMPLETE_FAILED", null, null)
                    }
                }
            }.addOnFailureListener {
                completing = false
                result.error("CHECK_FAILED", null, null)
            }
        } catch (_: Exception) {
            completing = false
            result.error("COMPLETE_FAILED", null, null)
        }
    }

    private fun openStore(result: MethodChannel.Result) {
        val id = activity.packageName
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW,
                Uri.parse("market://details?id=$id")).setPackage("com.android.vending"))
        } catch (_: ActivityNotFoundException) {
            activity.startActivity(Intent(Intent.ACTION_VIEW,
                Uri.parse("https://play.google.com/store/apps/details?id=$id")))
        }
        result.success(null)
    }

    private fun stopListening() {
        sink = null
        if (listening) {
            try { manager.unregisterListener(listener) } catch (_: Exception) {}
            listening = false
        }
    }

    fun close() {
        stopListening()
        events.setStreamHandler(null)
        methods.setMethodCallHandler(null)
    }
}
