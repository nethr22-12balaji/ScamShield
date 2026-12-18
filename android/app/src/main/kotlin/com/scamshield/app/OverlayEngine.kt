package com.scamshield.app

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Rect
import android.os.Build
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class OverlayEngine(private val context: Context) {

    private val windowManager: WindowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val activeOverlays = mutableMapOf<String, View>()
    private val revealedNodeIds = mutableSetOf<String>()

    fun showSuspiciousOverlay(nodeId: String, bounds: Rect) {
        if (revealedNodeIds.contains(nodeId)) return
        if (activeOverlays.containsKey(nodeId)) {
            updateOverlayBounds(nodeId, bounds)
            return
        }

        val view = View(context).apply {
            setBackgroundColor(Color.parseColor("#4DFFEB3B")) // Subtle yellow, 30% opacity
        }

        addOverlayView(nodeId, view, bounds, touchable = false)
    }

    fun showHighRiskOverlay(nodeId: String, bounds: Rect) {
        if (revealedNodeIds.contains(nodeId)) return
        if (activeOverlays.containsKey(nodeId)) {
            updateOverlayBounds(nodeId, bounds)
            return
        }

        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#E6000000")) // Solid translucent black overlay
        }

        val warningText = TextView(context).apply {
            text = "🛡️ You are in safe hands!"
            setTextColor(Color.WHITE)
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 4)
        }

        val revealButton = Button(context).apply {
            text = "Dismiss"
            textSize = 10f
            setBackgroundColor(Color.parseColor("#444444"))
            setTextColor(Color.WHITE)
            setPadding(8, 0, 8, 0)
            setOnClickListener {
                removeOverlay(nodeId)
                revealedNodeIds.add(nodeId)
            }
        }

        layout.addView(warningText)
        layout.addView(revealButton)

        addOverlayView(nodeId, layout, bounds, touchable = true)
    }

    fun showPiiWarningOverlay(nodeId: String, bounds: Rect) {
        if (revealedNodeIds.contains(nodeId)) return
        if (activeOverlays.containsKey(nodeId)) {
            updateOverlayBounds(nodeId, bounds)
            return
        }

        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#E6FF9800")) // Orange translucent
        }

        val warningText = TextView(context).apply {
            text = "⚠️ PII Warning"
            setTextColor(Color.WHITE)
            textSize = 12f
            gravity = Gravity.CENTER
        }

        layout.addView(warningText)
        layout.setOnClickListener {
            removeOverlay(nodeId)
            revealedNodeIds.add(nodeId)
        }

        addOverlayView(nodeId, layout, bounds, touchable = true)
    }

    private fun updateOverlayBounds(nodeId: String, bounds: Rect) {
        val view = activeOverlays[nodeId] ?: return
        try {
            val params = view.layoutParams as WindowManager.LayoutParams
            val w = bounds.width() + 10
            val h = Math.max(bounds.height() + 10, 100)
            
            // Only update if bounds actually changed significantly
            if (Math.abs(params.x - Math.max(0, bounds.left - 5)) > 2 || 
                Math.abs(params.y - Math.max(0, bounds.top - 5)) > 2 ||
                Math.abs(params.width - w) > 2 ||
                Math.abs(params.height - h) > 2) {
                
                params.x = Math.max(0, bounds.left - 5)
                params.y = Math.max(0, bounds.top - 5)
                params.width = w
                params.height = h
                windowManager.updateViewLayout(view, params)
            }
        } catch (e: Exception) {
            Log.e("OverlayEngine", "Failed to update overlay", e)
        }
    }

    private fun addOverlayView(nodeId: String, view: View, bounds: Rect, touchable: Boolean) {
        try {
            var flags = if (touchable) {
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
            } else {
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                flags = flags or WindowManager.LayoutParams.FLAG_BLUR_BEHIND
            }

            val w = bounds.width() + 10
            val h = Math.max(bounds.height() + 10, 100)

            val params = WindowManager.LayoutParams(
                w, h,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else WindowManager.LayoutParams.TYPE_PHONE,
                flags,
                PixelFormat.TRANSLUCENT
            )
            params.gravity = Gravity.TOP or Gravity.START
            params.x = Math.max(0, bounds.left - 5)
            params.y = Math.max(0, bounds.top - 5)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                params.blurBehindRadius = 40
            }

            windowManager.addView(view, params)
            activeOverlays[nodeId] = view
        } catch (e: Exception) {
            Log.e("OverlayEngine", "Failed to add overlay", e)
        }
    }

    fun removeOverlay(nodeId: String) {
        activeOverlays.remove(nodeId)?.let { view ->
            try {
                windowManager.removeView(view)
            } catch (e: Exception) {
                Log.e("OverlayEngine", "Failed to remove overlay", e)
            }
        }
    }

    private val missingCount = mutableMapOf<String, Int>()

    fun removeInactiveOverlays(activeNodes: Set<String>) {
        val iterator = activeOverlays.entries.iterator()
        while (iterator.hasNext()) {
            val entry = iterator.next()
            val nodeId = entry.key
            if (!activeNodes.contains(nodeId)) {
                val count = missingCount.getOrDefault(nodeId, 0) + 1
                if (count > 2) { // Allow it to be missing for 2 scans before removing
                    try {
                        windowManager.removeView(entry.value)
                    } catch (e: Exception) {
                        Log.e("OverlayEngine", "Failed to remove inactive overlay", e)
                    }
                    iterator.remove()
                    missingCount.remove(nodeId)
                } else {
                    missingCount[nodeId] = count
                }
            } else {
                missingCount.remove(nodeId)
            }
        }
    }

    fun clearAllOverlays() {
        activeOverlays.values.forEach { view ->
            try {
                windowManager.removeView(view)
            } catch (e: Exception) {
                Log.e("OverlayEngine", "Failed to remove overlay", e)
            }
        }
        activeOverlays.clear()
        // We do not clear revealedNodeIds to ensure they don't pop back up while on same screen
    }

    fun resetRevealed() {
        revealedNodeIds.clear()
    }
}
