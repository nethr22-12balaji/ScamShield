package com.scamshield.app

import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "scamshield/native"
    private var channel: MethodChannel? = null
    // Text received through Android's Share sheet ("Share to ScamShield")
    private var sharedText: String? = null

    private fun captureShared(intent: Intent?) {
        if (intent?.action == Intent.ACTION_SEND && intent.type?.startsWith("text/") == true) {
            sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureShared(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        captureShared(intent)
        sharedText?.let { channel?.invokeMethod("sharedText", it) }
        sharedText = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val store = DetectionStore(this)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(android.net.Uri.parse("package:$packageName"))
                        )
                        result.success(null)
                    }
                    "isAccessibilityEnabled" -> result.success(isServiceEnabled())
                    "analyzeText" -> {
                        val v = ScamEngine.analyze(call.argument<String>("text") ?: "")
                        result.success(
                            mapOf(
                                "level" to v.level.name,
                                "score" to v.score,
                                "type" to v.type.label,
                                "reasons" to v.reasons,
                            )
                        )
                    }
                    "checkPayee" -> {
                        val r = UpiGuard.checkPayee(
                            call.argument<String>("payload") ?: "",
                            call.argument<Boolean>("receiving") ?: false,
                        )
                        result.success(
                            mapOf(
                                "level" to r.level.name,
                                "headline" to r.headline,
                                "name" to r.payeeName,
                                "vpa" to r.vpa,
                                "amount" to r.amount,
                                "checks" to r.checks.map { mapOf("ok" to it.ok, "text" to it.text) },
                            )
                        )
                    }
                    "redact" -> result.success(Redactor.redact(call.argument<String>("text") ?: ""))
                    "identifiers" -> result.success(
                        Redactor.identifiers(call.argument<String>("text") ?: "")
                            .map { mapOf("kind" to it.kind, "value" to it.value) }
                    )
                    "getDetections" -> result.success(store.all())
                    "clearDetections" -> { store.clear(); result.success(null) }
                    "getSharedText" -> { result.success(sharedText); sharedText = null }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun isServiceEnabled(): Boolean {
        val expected = "$packageName/.ScamShieldAccessibilityService"
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
            ?: return false
        return enabled.split(":").any { it.equals(expected, ignoreCase = true) }
    }
}
