package com.scamshield.app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * On-device log of what ScamShield caught. Stores the scam type, app and reasons only,
 * never the message text itself. The Flutter UI reads it through a method channel,
 * so it works even when the app UI wasn't running when the scam appeared.
 */
class DetectionStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("scamshield_log", Context.MODE_PRIVATE)

    @Synchronized
    fun add(level: String, type: String, pkg: String, reasons: List<String>) {
        val arr = load()
        val o = JSONObject()
            .put("t", System.currentTimeMillis())
            .put("level", level)
            .put("type", type)
            .put("app", pkg)
            .put("reasons", JSONArray(reasons))
        arr.put(o)
        // keep the newest 200
        val trimmed = JSONArray()
        for (i in maxOf(0, arr.length() - 200) until arr.length()) trimmed.put(arr.get(i))
        prefs.edit().putString("log", trimmed.toString()).apply()
    }

    @Synchronized
    fun all(): String = prefs.getString("log", "[]") ?: "[]"

    @Synchronized
    fun clear() = prefs.edit().remove("log").apply()

    private fun load(): JSONArray = try { JSONArray(prefs.getString("log", "[]")) } catch (e: Exception) { JSONArray() }
}
