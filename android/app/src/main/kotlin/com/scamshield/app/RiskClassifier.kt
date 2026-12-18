package com.scamshield.app

import java.util.concurrent.ConcurrentHashMap

/**
 * Thin, Android-facing wrapper around [ScamEngine].
 *
 * Everything runs on-device. Raw screen text is never sent anywhere. A cloud
 * explanation step (Gemini, via a redacting proxy) is a later, opt-in layer.
 */
object RiskClassifier {

    enum class RiskLevel { SAFE, SUSPICIOUS, HIGH_RISK }

    data class ClassificationResult(
        val riskLevel: RiskLevel,
        val confidence: Double,
        val scamType: String,
        val reasoning: String,
        val indicators: List<String>,
    )

    private const val CACHE_MAX_SIZE = 500
    private val cache = ConcurrentHashMap<Int, ClassificationResult>()

    private val SAFE_RESULT = ClassificationResult(RiskLevel.SAFE, 0.0, "None", "", emptyList())

    fun classify(text: String): ClassificationResult {
        val key = text.trim().lowercase().hashCode()
        cache[key]?.let { return it }

        val v = ScamEngine.analyze(text)
        val result = if (v.level == ScamEngine.Level.SAFE) SAFE_RESULT else ClassificationResult(
            riskLevel = if (v.level == ScamEngine.Level.HIGH_RISK) RiskLevel.HIGH_RISK else RiskLevel.SUSPICIOUS,
            confidence = (v.score / 100.0).coerceIn(0.0, 1.0),
            scamType = v.type.label,
            reasoning = v.reasons.joinToString("; "),
            indicators = v.reasons,
        )

        if (cache.size >= CACHE_MAX_SIZE) cache.clear()
        cache[key] = result
        return result
    }

    fun containsPII(text: String): Boolean = ScamEngine.containsSensitiveInput(text)

    fun clearCache() = cache.clear()
}
