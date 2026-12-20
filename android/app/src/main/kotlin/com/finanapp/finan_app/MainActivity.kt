package com.finanapp.finan_app

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var apkInstaller: ApkInstaller? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        apkInstaller = ApkInstaller(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        apkInstaller?.dispose()
        apkInstaller = null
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
}
