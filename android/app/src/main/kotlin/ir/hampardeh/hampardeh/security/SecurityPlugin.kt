package ir.hampardeh.hampardeh.security

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Method channel `ir.hampardeh/security`:
 *  - assess      -> { signals: [String], signatureOk: Boolean }   (runs off the UI thread)
 *  - setSecure   -> toggles FLAG_SECURE on the activity window (screenshots, recording, recents thumbnail)
 *  - isCaptured  -> always false on Android (FLAG_SECURE already blocks capture of the window)
 * Event channel `ir.hampardeh/capture` exists for API parity with iOS and never emits on Android.
 */
class SecurityPlugin(private val activity: Activity) {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "ir.hampardeh/security").setMethodCallHandler { call, result ->
            when (call.method) {
                "assess" -> io.execute {
                    val r = try {
                        SecurityChecks(activity.applicationContext).assess()
                    } catch (t: Throwable) {
                        mapOf("signals" to emptyList<String>(), "signatureOk" to true)
                    }
                    main.post { result.success(r) }
                }
                "setSecure" -> {
                    val on = call.argument<Boolean>("on") == true
                    activity.runOnUiThread {
                        if (on) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                }
                "isCaptured" -> result.success(false)
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "ir.hampardeh/capture").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {}
            override fun onCancel(arguments: Any?) {}
        })
    }
}
