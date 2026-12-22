package com.finanapp.finan_app

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity because the fingerprint dialog needs one.
class MainActivity : FlutterFragmentActivity() {
    private var apkInstaller: ApkInstaller? = null
    private var notifications: NotificationsChannel? = null
    private var privacy: MethodChannel? = null
    private var share: ShareChannel? = null
    private var ocr: OcrChannel? = null
    private var receiptCamera: ReceiptCamera? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        apkInstaller = ApkInstaller(this, flutterEngine.dartExecutor.binaryMessenger)
        notifications = NotificationsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        share = ShareChannel(flutterEngine.dartExecutor.binaryMessenger)
        ocr = OcrChannel(flutterEngine.dartExecutor.binaryMessenger)
        receiptCamera = ReceiptCamera(this, flutterEngine.dartExecutor.binaryMessenger)
        privacy = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "finan/privacy").apply {
            setMethodCallHandler { call, result ->
                // Before Android 13 screenshots are always blocked, see onCreate.
                val optional = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
                when (call.method) {
                    "canBlockScreenshots" -> result.success(optional)
                    "setBlockScreenshots" -> {
                        if (optional) {
                            val flag = WindowManager.LayoutParams.FLAG_SECURE
                            if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        apkInstaller?.dispose()
        apkInstaller = null
        notifications?.dispose()
        notifications = null
        privacy?.setMethodCallHandler(null)
        privacy = null
        share?.dispose()
        share = null
        ocr?.dispose()
        ocr = null
        receiptCamera?.dispose()
        receiptCamera = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Hide balances from the recent-apps (task switcher) preview.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Android 13+: blank preview only; in-app screenshots still work.
            setRecentsScreenshotEnabled(false)
        } else {
            // Older Android has no preview-only switch: FLAG_SECURE also
            // blocks screenshots and screen recording.
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    @Deprecated("The activity result API would need a new dependency")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (receiptCamera?.onActivityResult(requestCode, resultCode) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    // ShareReceiverActivity brings this activity back with something shared.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        notifyIfShared()
    }

    override fun onResume() {
        super.onResume()
        notifyIfShared()
    }

    private fun notifyIfShared() {
        if (SharedHolder.hasPending()) share?.notifyShared()
    }
}
