package com.scamshield.app

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * A single warning card pinned to the top of the screen.
 *
 * Unlike a blur, it never hides the message: scam victims need to SEE the text and
 * be told what it is. Uses TYPE_ACCESSIBILITY_OVERLAY, so no "draw over apps"
 * permission is needed, only the accessibility service itself.
 */
class WarningBanner(private val service: AccessibilityService) {

    private val wm = service.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var view: View? = null
    var currentKey: Int? = null
        private set

    val isShowing get() = view != null

    private fun dp(v: Int) = (v * service.resources.displayMetrics.density).toInt()

    fun show(
        key: Int,
        high: Boolean,
        typeLabel: String,
        title: String,
        body: String,
        okLabel: String,
        callLabel: String?,
        onDismiss: () -> Unit,
        onCall: () -> Unit,
    ) {
        hide()
        val bg = if (high) Color.parseColor("#B3261E") else Color.parseColor("#F5B301")
        val fg = if (high) Color.WHITE else Color.parseColor("#1B1B1F")

        val root = LinearLayout(service).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(16), dp(18), dp(14))
            background = GradientDrawable().apply {
                setColor(bg)
                cornerRadius = dp(20).toFloat()
            }
            elevation = dp(12).toFloat()
        }

        fun tv(text: String, sp: Float, bold: Boolean, alpha: Float = 1f) = TextView(service).apply {
            this.text = text
            setTextColor(fg)
            this.alpha = alpha
            textSize = sp
            if (bold) setTypeface(typeface, Typeface.BOLD)
        }

        root.addView(tv("⚠  $title", 18f, true))
        root.addView(tv(typeLabel, 13f, true, 0.85f).apply { setPadding(0, dp(2), 0, dp(6)) })
        root.addView(tv(body, 15f, false))

        val row = LinearLayout(service).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
            setPadding(0, dp(12), 0, 0)
        }
        fun button(label: String, filled: Boolean, onClick: () -> Unit) = TextView(service).apply {
            text = label
            textSize = 15f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(10), dp(16), dp(10))
            setTextColor(if (filled) bg else fg)
            background = GradientDrawable().apply {
                cornerRadius = dp(24).toFloat()
                if (filled) setColor(fg) else setStroke(dp(2), fg)
            }
            setOnClickListener { onClick() }
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                .apply { marginStart = dp(10) }
        }
        if (callLabel != null) row.addView(button(callLabel, false) { onCall() })
        row.addView(button(okLabel, true) { onDismiss() })
        root.addView(row)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP
            horizontalMargin = 0.03f
            y = dp(36)
        }
        try {
            wm.addView(root, params)
            view = root
            currentKey = key
        } catch (e: Exception) {
            view = null
            currentKey = null
        }
    }

    fun hide() {
        view?.let { try { wm.removeView(it) } catch (_: Exception) {} }
        view = null
        currentKey = null
    }
}
