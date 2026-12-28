package com.scamshield.app

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.net.Uri
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import kotlinx.coroutines.*

/**
 * Reads on-screen text (only while the user has enabled this service), runs it through
 * the on-device [ScamEngine] / [UpiGuard], and shows one clear warning banner.
 * Nothing is uploaded. Password fields are never read.
 */
class ScamShieldAccessibilityService : AccessibilityService() {

    private val scope = CoroutineScope(Dispatchers.Default + SupervisorJob())
    private lateinit var banner: WarningBanner
    private lateinit var store: DetectionStore

    private var scanJob: Job? = null
    private var lastScan = 0L
    private var cleanScans = 0
    private var lastPackage = ""

    private val dismissed = HashSet<Int>()
    private val logged = HashSet<Int>()
    private val verdictCache = object : LinkedHashMap<Int, ScamEngine.Verdict>(256, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<Int, ScamEngine.Verdict>?) = size > 400
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        banner = WarningBanner(this)
        store = DetectionStore(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || pkg in IGNORED || pkg.contains("inputmethod")) return

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && pkg != lastPackage) {
            lastPackage = pkg
            dismissed.clear()
            cleanScans = 0
        }
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_VIEW_SCROLLED
        ) return

        // Debounce bursts of events, but never starve: scan at least every 1.5s while changing.
        scanJob?.cancel()
        val now = System.currentTimeMillis()
        val wait = if (now - lastScan >= MAX_WAIT_MS) 0L else DEBOUNCE_MS
        scanJob = scope.launch {
            delay(wait)
            lastScan = System.currentTimeMillis()
            scan(pkg)
        }
    }

    private suspend fun scan(pkg: String) {
        val root = rootInActiveWindow ?: return
        val rootPkg = root.packageName?.toString() ?: pkg
        if (rootPkg == packageName || rootPkg in IGNORED) return

        val texts = ArrayList<String>()
        var typed: String? = null
        collect(root, texts, 0, intArrayOf(0)) { typed = it }

        var best: ScamEngine.Verdict? = null
        for (t in texts) {
            val v = cached(t)
            if (v.level != ScamEngine.Level.SAFE && v.score > (best?.score ?: 0)) best = v
        }
        // UPI apps: a screen asking the user to PAY something they may think they receive.
        UpiGuard.analyzeUpiScreen(rootPkg, texts.joinToString(" "))?.let { u ->
            if (u.score > (best?.score ?: 0)) best = u
        }
        // Sending an OTP / card / Aadhaar from a chat app.
        if (best == null && typed != null && rootPkg in MESSAGING && ScamEngine.containsSensitiveInput(typed!!)) {
            best = ScamEngine.Verdict(
                ScamEngine.Level.SUSPICIOUS, 50, ScamEngine.ScamType.OTP_THEFT,
                listOf("You are about to send an OTP, card or Aadhaar number. Scammers ask for these."),
            )
        }

        val verdict = best
        withContext(Dispatchers.Main) {
            if (verdict == null) {
                if (banner.isShowing && ++cleanScans >= 3) banner.hide()
                return@withContext
            }
            cleanScans = 0
            val key = verdict.reasons.hashCode() * 31 + verdict.type.ordinal
            if (key in dismissed || banner.currentKey == key) return@withContext
            present(key, verdict, rootPkg)
        }
    }

    private fun present(key: Int, v: ScamEngine.Verdict, pkg: String) {
        val lang = BannerText.language(this)
        val high = v.level == ScamEngine.Level.HIGH_RISK
        val text = BannerText.compose(v.type, high, lang)
        // Reasons are English-only for now; show them only to English users.
        val body = if (lang == "en") "${v.reasons.take(2).joinToString(" ")}\n\n${text.advice}" else text.advice
        banner.show(
            key = key,
            high = high,
            typeLabel = BannerText.typeLabel(v.type, lang),
            title = text.title,
            body = body,
            okLabel = BannerText.okLabel(lang),
            callLabel = if (high) BannerText.callLabel(lang) else null,
            onDismiss = { dismissed.add(key); banner.hide() },
            onCall = {
                dismissed.add(key)
                banner.hide()
                startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:1930")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            },
        )
        if (logged.add(key)) store.add(v.level.name, v.type.label, pkg, v.reasons)
    }

    private fun cached(text: String): ScamEngine.Verdict {
        val k = text.hashCode()
        return synchronized(verdictCache) { verdictCache.getOrPut(k) { ScamEngine.analyze(text) } }
    }

    private fun collect(
        node: AccessibilityNodeInfo?, out: MutableList<String>, depth: Int, count: IntArray,
        onTyped: (String) -> Unit,
    ) {
        if (node == null || depth > 30 || count[0]++ > MAX_NODES) return
        if (node.isPassword) return // never read passwords / PINs
        if (!node.isVisibleToUser) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length in MIN_TEXT..MAX_TEXT) {
            if (node.isEditable) onTyped(text) else out.add(text)
        }
        for (i in 0 until node.childCount) collect(node.getChild(i), out, depth + 1, count, onTyped)
    }

    override fun onInterrupt() { if (::banner.isInitialized) banner.hide() }

    override fun onDestroy() {
        super.onDestroy()
        scope.cancel()
        if (::banner.isInitialized) banner.hide()
    }

    private companion object {
        const val DEBOUNCE_MS = 250L
        const val MAX_WAIT_MS = 1500L
        const val MAX_NODES = 500
        const val MIN_TEXT = 8
        const val MAX_TEXT = 2000
        val IGNORED = setOf("com.android.systemui", "com.android.launcher3")
        val MESSAGING = setOf(
            "com.whatsapp", "com.whatsapp.w4b", "org.telegram.messenger", "com.google.android.apps.messaging",
            "com.samsung.android.messaging", "com.truecaller", "com.facebook.orca", "com.instagram.android",
        )
    }
}
