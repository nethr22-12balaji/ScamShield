package com.scamshield.app

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.graphics.Rect
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import kotlinx.coroutines.*

class ScamShieldAccessibilityService : AccessibilityService() {

    private lateinit var overlayEngine: OverlayEngine
    private var lastWindowId = -1

    // Coroutine scope tied to service lifecycle
    private val serviceScope = CoroutineScope(Dispatchers.Main + SupervisorJob())

    // Track which nodes already have a Gemini classification pending
    private val pendingGeminiNodes = mutableSetOf<String>()

    // Track which text content has already been broadcasted to Flutter to prevent duplicate logs
    private val broadcastedTexts = mutableSetOf<String>()

    // Throttle scanning to prevent lagging the entire device
    private var scanJob: Job? = null
    private var lastScanTime = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        overlayEngine = OverlayEngine(this)
        Log.d("ScamShieldService", "Accessibility Service Connected — Gemini AI classifier active")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            val currentWindowId = event.windowId
            if (currentWindowId != lastWindowId) {
                overlayEngine.clearAllOverlays()
                overlayEngine.resetRevealed()
                pendingGeminiNodes.clear()
                broadcastedTexts.clear()
                lastWindowId = currentWindowId
            }
        }

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED ||
            event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED ||
            event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            
            val currentTime = System.currentTimeMillis()
            if (currentTime - lastScanTime < 32) return // Cap at ~30 FPS
            lastScanTime = currentTime

            scanJob?.cancel()
            scanJob = serviceScope.launch(Dispatchers.Default) {
                try {
                    val rootNode = rootInActiveWindow
                    if (rootNode != null) {
                        val foregroundPackage = rootNode.packageName?.toString() ?: event.packageName?.toString() ?: "Unknown App"
                        
                        // Prevent scanning our own app to avoid infinite logging loops
                        if (foregroundPackage == applicationContext.packageName) {
                            return@launch
                        }

                        val activeNodes = mutableSetOf<String>()
                        val groupName = extractChatTitle(rootNode)
                        scanNodes(rootNode, activeNodes, foregroundPackage, groupName, mutableMapOf<String, Int>())
                        
                        withContext(Dispatchers.Main) {
                            overlayEngine.removeInactiveOverlays(activeNodes)
                        }
                    }
                } catch (e: Exception) {
                    Log.e("ScamShieldService", "Scan error", e)
                }
            }
        }
    }

    private fun extractChatTitle(rootNode: AccessibilityNodeInfo?): String {
        if (rootNode == null) return "Unknown Group/Sender"
        val queue = java.util.LinkedList<AccessibilityNodeInfo>()
        queue.add(rootNode)
        var fallbackTitle = "Unknown Group/Sender"
        
        while (queue.isNotEmpty()) {
            val node = queue.removeFirst()
            val text = node.text?.toString()
            val viewId = node.viewIdResourceName?.lowercase() ?: ""
            
            if (!text.isNullOrBlank() && text.length < 50 && (viewId.contains("title") || viewId.contains("name") || viewId.contains("header") || viewId.contains("action_bar"))) {
                return text
            }
            
            val bounds = Rect()
            node.getBoundsInScreen(bounds)
            if (!text.isNullOrBlank() && bounds.top in 1..250 && fallbackTitle == "Unknown Group/Sender" && text.length < 40) {
                fallbackTitle = text
            }
            
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
        }
        return fallbackTitle
    }

    private fun scanNodes(
        node: AccessibilityNodeInfo?, 
        activeNodes: MutableSet<String>, 
        packageName: String, 
        groupName: String,
        textOccurrences: MutableMap<String, Int>
    ) {
        if (node == null) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length >= 5) {
            val occurrence = textOccurrences.getOrDefault(text, 0)
            textOccurrences[text] = occurrence + 1

            // overlayNodeId must be unique per physical node on screen to allow multiple overlays
            val overlayNodeId = "ovl_${node.hashCode()}_${text.hashCode()}"
            activeNodes.add(overlayNodeId)

            // semanticNodeId represents the N-th occurrence of this text on screen.
            // It perfectly deduplicates identical messages across scrolls, while allowing 
            // multiple identical messages to be logged if they appear simultaneously.
            val semanticNodeId = "sem_${text.hashCode()}_$occurrence"

            val bounds = Rect()
            node.getBoundsInScreen(bounds)

            if (bounds.width() > 0 && bounds.height() > 0) {
                if (node.isEditable) {
                    if (RiskClassifier.containsPII(text)) {
                        overlayEngine.showPiiWarningOverlay(overlayNodeId, bounds)
                    }
                } else {
                    val instantLevel = RiskClassifier.classifyText(text)
                    if (instantLevel != RiskClassifier.RiskLevel.SAFE) {
                        applyOverlay(overlayNodeId, bounds, instantLevel)
                        
                        if (!broadcastedTexts.contains(semanticNodeId)) {
                            broadcastedTexts.add(semanticNodeId)
                            broadcastThreat(text, instantLevel, "Keyword match (fast path)", "Detection", emptyList(), packageName, groupName)
                        }
                    }

                    if (!pendingGeminiNodes.contains(semanticNodeId)) {
                        pendingGeminiNodes.add(semanticNodeId)
                        launchGeminiClassification(overlayNodeId, semanticNodeId, bounds, text, packageName, groupName)
                    } else {
                        // If it's already classified, we still need to draw the overlay if it was a threat!
                        // But since we don't cache the result here easily, we rely on the fast path or 
                        // the fact that Gemini might have already drawn it. 
                        // Actually, if it's in broadcastedTexts, we know it's a threat.
                        if (broadcastedTexts.contains(semanticNodeId)) {
                            // We don't have the exact risk level cached, but we can default to suspicious 
                            // to ensure the blur stays active on scroll.
                            applyOverlay(overlayNodeId, bounds, RiskClassifier.RiskLevel.SUSPICIOUS)
                        }
                    }
                }
            }
        }

        for (i in 0 until node.childCount) {
            scanNodes(node.getChild(i), activeNodes, packageName, groupName, textOccurrences)
        }
    }

    private fun launchGeminiClassification(
        overlayNodeId: String, 
        semanticNodeId: String, 
        bounds: Rect, 
        text: String, 
        packageName: String, 
        groupName: String
    ) {
        serviceScope.launch {
            try {
                val result = withContext(Dispatchers.IO) {
                    RiskClassifier.classifyWithGemini(text)
                }

                if (result.riskLevel != RiskClassifier.RiskLevel.SAFE) {
                    applyOverlay(overlayNodeId, bounds, result.riskLevel)
                    
                    if (!broadcastedTexts.contains(semanticNodeId)) {
                        broadcastedTexts.add(semanticNodeId)
                        broadcastThreat(
                            text,
                            result.riskLevel,
                            result.reasoning,
                            result.groomingStage,
                            result.indicators,
                            packageName,
                            groupName
                        )
                    }
                }
            } catch (e: Exception) {
                Log.e("ScamShieldService", "Gemini classification failed for node $semanticNodeId", e)
            }
        }
    }

    private fun applyOverlay(nodeId: String, bounds: Rect, riskLevel: RiskClassifier.RiskLevel) {
        serviceScope.launch(Dispatchers.Main) {
            when (riskLevel) {
                RiskClassifier.RiskLevel.HIGH_RISK -> {
                    overlayEngine.showHighRiskOverlay(nodeId, bounds)
                }
                RiskClassifier.RiskLevel.SUSPICIOUS -> {
                    overlayEngine.showSuspiciousOverlay(nodeId, bounds)
                }
                RiskClassifier.RiskLevel.SAFE -> {}
            }
        }
    }

    private fun broadcastThreat(
        text: String,
        riskLevel: RiskClassifier.RiskLevel,
        reasoning: String,
        groomingStage: String,
        indicators: List<String>,
        packageName: String,
        groupName: String
    ) {
        val intent = Intent("com.scamshield.THREAT_DETECTED")
        intent.setPackage(applicationContext.packageName) // Explicitly target this app to bypass RECEIVER_NOT_EXPORTED drops
        
        val levelStr = if (riskLevel == RiskClassifier.RiskLevel.HIGH_RISK) "HIGH_RISK" else "SUSPICIOUS"
        val snippet = if (text.length > 80) text.substring(0, 77) + "..." else text
        
        try {
            val jsonObject = org.json.JSONObject()
            jsonObject.put("id", "THR-${System.currentTimeMillis() % 10000}")
            jsonObject.put("riskLevel", levelStr)
            jsonObject.put("sampleSnippet", snippet)
            jsonObject.put("confidence", 0.95)
            jsonObject.put("platform", packageName)
            jsonObject.put("groomingStage", groomingStage)
            
            val indicatorsArray = org.json.JSONArray()
            indicators.forEach { indicatorsArray.put(it) }
            jsonObject.put("behavioralIndicators", indicatorsArray)
            
            jsonObject.put("semanticReasoning", reasoning)
            jsonObject.put("appName", packageName)
            jsonObject.put("senderName", groupName)
            
            intent.putExtra("threatJson", jsonObject.toString())
            sendBroadcast(intent)
        } catch (e: Exception) {
            Log.e("ScamShieldService", "Error building broadcast JSON", e)
        }
    }

    override fun onInterrupt() {
        Log.d("ScamShieldService", "Accessibility Service Interrupted")
        if (::overlayEngine.isInitialized) {
            overlayEngine.clearAllOverlays()
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        serviceScope.cancel()
        if (::overlayEngine.isInitialized) {
            overlayEngine.clearAllOverlays()
        }
    }
}
