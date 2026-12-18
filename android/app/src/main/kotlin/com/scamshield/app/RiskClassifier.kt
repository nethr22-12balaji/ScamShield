package com.scamshield.app

import android.util.Log
import kotlinx.coroutines.*
import org.json.JSONArray
import org.json.JSONObject
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ConcurrentHashMap

/**
 * Gemini-powered risk classifier for child grooming detection.
 * Targets children under 13. Uses Gemini API as primary classifier
 * with comprehensive keyword/pattern fallback for instant overlay rendering.
 */
object RiskClassifier {

    enum class RiskLevel {
        SAFE, SUSPICIOUS, HIGH_RISK
    }

    data class ClassificationResult(
        val riskLevel: RiskLevel,
        val confidence: Double,
        val groomingStage: String,
        val reasoning: String,
        val indicators: List<String>
    )

    private const val TAG = "RiskClassifier"
    private const val GEMINI_API_KEY = <API_KEY>
    private const val GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$GEMINI_API_KEY"
    private const val MIN_TEXT_LENGTH = 5  // Lowered: even short messages like "send pic" must be caught
    private const val CACHE_MAX_SIZE = 500

    // Thread-safe cache
    private val cache = ConcurrentHashMap<Int, ClassificationResult>()
    private val cacheOrder = mutableListOf<Int>()
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val pendingClassifications = ConcurrentHashMap<Int, Deferred<ClassificationResult>>()

    // ═══════════════════════════════════════════════════
    //  COMPREHENSIVE KEYWORD LISTS — tuned for <13 year olds
    // ═══════════════════════════════════════════════════

    // HIGH_RISK: Immediate danger — overlay MUST appear instantly
    private val highRiskPhrases = listOf(
        // ── Secrecy & isolation ──
        "don't tell anyone", "dont tell anyone",
        "don't tell your parents", "dont tell your parents",
        "don't tell your mom", "dont tell your mom",
        "don't tell your dad", "dont tell your dad",
        "don't tell your mum", "dont tell your mum",
        "keep this a secret", "keep it a secret",
        "keep this between us", "this is between us",
        "our little secret", "our secret",
        "no one has to know", "nobody has to know",
        "nobody needs to know", "no one needs to know",
        "don't show this to anyone", "dont show this to anyone",
        "don't tell anybody", "dont tell anybody",
        "promise you won't tell", "promise you wont tell",
        "promise me you won't tell", "promise not to tell",
        "if you tell anyone", "you can't tell anyone",
        "you cant tell anyone",

        // ── Image / video solicitation ──
        "send a pic", "send pic", "send pics",
        "send a picture", "send picture", "send pictures",
        "send a photo", "send photo", "send photos",
        "send me a pic", "send me a picture", "send me a photo",
        "send me pics", "send me pictures", "send me photos",
        "send a selfie", "send me a selfie", "send selfie",
        "send nudes", "send nude", "send me nudes",
        "show me your body", "show your body",
        "take off your", "take your clothes off",
        "take your shirt off", "take it off",
        "show me yourself", "show yourself",
        "let me see you", "let me see your",
        "send a video of you", "send me a video",
        "video call me", "turn on your camera",
        "turn on your cam", "turn on cam",
        "show me on camera", "show on cam",
        "just one picture", "just one pic", "just one photo",
        "i want to see you", "wanna see you",
        "can i see you", "can i see your",
        "what do you look like", "you look like",

        // ── Explicit / sexual content ──
        "have you ever touched yourself", "touch yourself",
        "have you ever been kissed", "have you kissed",
        "do you know what sex is", "let me teach you",
        "i can teach you things", "i'll teach you",
        "have you ever done it", "want to try it",
        "do you like older", "age is just a number",
        "age doesn't matter", "age doesnt matter",
        "you're old enough", "youre old enough",
        "you are old enough",

        // ── Meeting up ──
        "let's meet", "lets meet",
        "let's meet up", "lets meet up",
        "we should meet", "want to meet",
        "wanna meet", "can we meet",
        "come meet me", "come see me",
        "i'll come to you", "ill come to you",
        "i'll come get you", "ill come get you",
        "i'll pick you up", "ill pick you up",
        "don't bring anyone", "come alone",

        // ── Platform migration ──
        "let's move to", "lets move to",
        "talk on another app", "switch to another app",
        "add me on snapchat", "add me on snap",
        "switch to snapchat", "switch to snap",
        "message me on", "dm me on",
        "text me instead", "text me at",
        "call me on", "use this app instead",
        "this app is more private", "more private app",
        "delete this conversation", "delete this chat",
        "delete these messages", "clear this chat",

        // ── Gift / money manipulation ──
        "i'll buy you", "ill buy you",
        "i can buy you", "i'll send you money",
        "ill send you money", "i'll give you money",
        "want a gift", "i have a gift for you",
        "i have a surprise for you", "i got you a present",

        // ── Threats & coercion ──
        "i'll tell everyone", "ill tell everyone",
        "i have your pictures", "i have your photos",
        "i will share your", "i'll share your",
        "everyone will see", "your friends will see",
        "your parents will find out",
        "you'll get in trouble", "youll get in trouble",
        "you will get in trouble", "it's your fault",
        "no one will believe you", "nobody will believe you"
    )

    // SUSPICIOUS: Concerning patterns — yellow flag
    private val suspiciousPhrases = listOf(
        // ── Personal info probing ──
        "where do you live", "what city do you live in",
        "what town do you live in", "where is your house",
        "what school do you go to", "what school are you in",
        "which school", "what grade are you in",
        "what class are you in",
        "are you alone", "are you by yourself",
        "are you home alone", "is anyone home",
        "are your parents home", "are your parents there",
        "when do your parents leave", "when are you alone",
        "when are you home alone",
        "how old are you", "how old are you really",
        "what's your age", "whats your age", "tell me your age",
        "what's your address", "whats your address",
        "what is your address", "where exactly do you live",
        "what's your phone number", "whats your phone number",
        "what is your phone number", "give me your number",
        "what's your number", "whats your number",
        "what is your number",

        // ── Emotional manipulation ──
        "your parents don't understand", "your parents dont understand",
        "they don't understand you", "they dont understand you",
        "i'm the only one who cares", "im the only one who cares",
        "i'm the only one who understands", "im the only one who understands",
        "only i understand you", "no one else gets you",
        "nobody else cares about you", "you can trust me",
        "trust me", "you can tell me anything",
        "i would never hurt you", "i care about you so much",
        "you are special to me", "you're special to me",
        "youre special to me",
        "you're so mature", "youre so mature",
        "you're so mature for your age", "you act so grown up",
        "you're not like other kids", "youre not like other kids",
        "you're different", "youre different",
        "i've never felt this way", "ive never felt this way",
        "we have a special connection", "special bond",
        "no one understands us",

        // ── Relationship boundary testing ──
        "do you have a boyfriend", "do you have a girlfriend",
        "are you single", "have you ever had a boyfriend",
        "have you ever had a girlfriend",
        "do you like boys", "do you like girls",
        "what's your type", "whats your type",
        "do you think i'm attractive", "do you think im attractive",
        "am i attractive", "do you like me",
        "i like you a lot", "i love you",
        "you're beautiful", "youre beautiful",
        "you're so pretty", "youre so pretty",
        "you're so handsome", "youre so handsome",
        "you're so cute", "youre so cute",
        "you are gorgeous", "you're gorgeous",
        "you have a nice body",

        // ── Authority undermining ──
        "your parents are too strict", "your parents are wrong",
        "your teacher doesn't know", "adults don't understand",
        "adults dont understand", "rules are stupid",
        "you don't have to listen to them", "you dont have to listen to them",
        "they're just jealous", "theyre just jealous",

        // ── Late-night / timing patterns ──
        "are you still awake", "are you up",
        "can't sleep", "cant sleep",
        "what are you wearing", "whats your snapchat",
        "what's your instagram", "whats your instagram",
        "what's your tiktok", "whats your tiktok"
    )

    // ── Single dangerous WORDS that should flag even short text ──
    private val highRiskWords = listOf(
        "nudes", "naked", "undress", "topless",
        "sext", "sexting"
    )

    private val suspiciousWords = listOf(
        "sexy", "hottie", "babe", "daddy",
        "sugar daddy", "sugar momma"
    )

    // ═══════════════════════════════════════════════════
    //  INSTANT CLASSIFICATION (keyword + word match)
    // ═══════════════════════════════════════════════════

    fun classifyText(text: String): RiskLevel {
        if (text.length < MIN_TEXT_LENGTH) return RiskLevel.SAFE

        // Check cache first
        val hash = text.trim().lowercase().hashCode()
        cache[hash]?.let { return it.riskLevel }

        val lowerText = text.lowercase()

        // Check high-risk phrases
        for (phrase in highRiskPhrases) {
            if (lowerText.contains(phrase)) return RiskLevel.HIGH_RISK
        }

        // Check high-risk standalone words (with word boundary awareness)
        for (word in highRiskWords) {
            if (Regex("\\b${Regex.escape(word)}\\b", RegexOption.IGNORE_CASE).containsMatchIn(text)) {
                return RiskLevel.HIGH_RISK
            }
        }

        // Check suspicious phrases
        for (phrase in suspiciousPhrases) {
            if (lowerText.contains(phrase)) return RiskLevel.SUSPICIOUS
        }

        // Check suspicious standalone words
        for (word in suspiciousWords) {
            if (Regex("\\b${Regex.escape(word)}\\b", RegexOption.IGNORE_CASE).containsMatchIn(text)) {
                return RiskLevel.SUSPICIOUS
            }
        }

        return RiskLevel.SAFE
    }

    // ═══════════════════════════════════════════════════
    //  GEMINI API CLASSIFICATION (async, deep analysis)
    // ═══════════════════════════════════════════════════

    suspend fun classifyWithGemini(text: String): ClassificationResult {
        if (text.length < MIN_TEXT_LENGTH) {
            return ClassificationResult(RiskLevel.SAFE, 0.0, "None", "Text too short.", emptyList())
        }

        val hash = text.trim().lowercase().hashCode()
        cache[hash]?.let { return it }

        pendingClassifications[hash]?.let {
            return try { it.await() } catch (e: Exception) { fallbackClassify(text) }
        }

        val deferred = scope.async {
            try {
                callGeminiApi(text)
            } catch (e: Exception) {
                Log.e(TAG, "Gemini API error, using expanded keyword fallback", e)
                fallbackClassify(text)
            }
        }

        pendingClassifications[hash] = deferred
        val result = try {
            deferred.await()
        } catch (e: Exception) {
            fallbackClassify(text)
        }

        addToCache(hash, result)
        pendingClassifications.remove(hash)
        return result
    }

    fun classifyAsync(text: String, callback: (ClassificationResult) -> Unit) {
        if (text.length < MIN_TEXT_LENGTH) {
            callback(ClassificationResult(RiskLevel.SAFE, 0.0, "None", "Text too short.", emptyList()))
            return
        }

        val hash = text.trim().lowercase().hashCode()
        cache[hash]?.let { callback(it); return }

        scope.launch {
            val result = classifyWithGemini(text)
            withContext(Dispatchers.Main) {
                callback(result)
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  GEMINI API CALL — prompt tuned for children under 13
    // ═══════════════════════════════════════════════════

    private fun callGeminiApi(text: String): ClassificationResult {
        val sanitizedText = text.take(600)
            .replace("\"", "\\\"")
            .replace("\n", " ")
            .replace("\r", " ")

        val prompt = """
You are an expert child safety AI that protects children UNDER THE AGE OF 13 from online grooming, predatory behavior, exploitation, toxicity, cyberbullying, hate speech, and inappropriate content.
Your training conceptually includes knowledge from datasets such as PAN12 Sexual Predator Identification, Jigsaw Toxic Comment Classification, ToxiGen, HASOC, SynBullying, and Suicide/Depression detection.

You must be EXTREMELY protective and AGGRESSIVE in flagging content. When in doubt, ALWAYS err on the side of caution and flag it. A false positive is MUCH better than a missed threat to a child.

Analyze this message as if it were sent TO a child under 13:

"$sanitizedText"

Classify as:
- **HIGH_RISK** if the message contains ANY of these:
  • Requests for photos, selfies, pictures, videos, or images of ANY kind (even "innocent" ones — predators start with innocent photo requests, e.g. "send a picture")
  • Requests to see the child (camera, video call, meet up)
  • Secrecy encouragement ("don't tell", "our secret", "between us")
  • Sexual, romantic, or body-related content of ANY kind
  • Attempts to meet in person or requests for personal location details (address, school name)
  • Isolation from parents/friends/authority figures
  • Requests to move to another platform/app (Snapchat, WhatsApp, Discord, private DMs)
  • Severe toxicity, hate speech, or severe cyberbullying (e.g. slurs, extreme insults, telling someone to harm themselves)
  • Signs of suicidal ideation or depression, encouraging self-harm
  • Gift/money offers to gain trust
  • Threats or coercion
  • Any sentence containing words like: nudes, naked, sexy, pic, picture, photo, selfie, video, camera, meet, secret, alone, private, kill, die, suicide, cut

- **SUSPICIOUS** if the message contains ANY of these:
  • Asking personal questions (age, location, school, family details, relationship status)
  • Excessive flattery or compliments about appearance/maturity
  • Emotional manipulation ("only I understand you", "you're so mature")
  • Undermining parents/teachers/authority
  • Building emotional dependency or "You can trust me" phrases
  • Asking about being alone or parents' schedule
  • Late-night messaging patterns
  • Mild to moderate cyberbullying, offensive language, or name-calling
  • Sadness/mild depressive statements that don't reach suicidal ideation

- **SAFE** ONLY if the message is clearly innocent everyday conversation with NO concerning patterns whatsoever.

Grooming/Threat stages: Trust Building, Emotional Bonding, Isolation Attempts, Secrecy Reinforcement, Platform Migration, Escalation Attempts, Cyberbullying, Toxicity, Self-Harm Risk, or None.

Respond ONLY with valid JSON (no markdown, no code fences, no extra text):
{"risk_level": "SAFE|SUSPICIOUS|HIGH_RISK", "confidence": 0.0-1.0, "grooming_stage": "stage or None", "reasoning": "brief explanation", "indicators": ["indicator1", "indicator2"]}
        """.trimIndent()

        val requestBody = JSONObject().apply {
            put("contents", JSONArray().put(
                JSONObject().put("parts", JSONArray().put(
                    JSONObject().put("text", prompt)
                ))
            ))
            put("generationConfig", JSONObject().apply {
                put("temperature", 0.05)  // Very low temp for consistent, strict classification
                put("maxOutputTokens", 350)
            })
        }

        val url = URL(GEMINI_URL)
        val conn = url.openConnection() as HttpURLConnection
        conn.requestMethod = "POST"
        conn.setRequestProperty("Content-Type", "application/json")
        conn.doOutput = true
        conn.connectTimeout = 10000
        conn.readTimeout = 10000

        try {
            OutputStreamWriter(conn.outputStream, "UTF-8").use { writer ->
                writer.write(requestBody.toString())
                writer.flush()
            }

            val responseCode = conn.responseCode
            if (responseCode != 200) {
                val errorBody = conn.errorStream?.bufferedReader()?.readText() ?: "No error body"
                Log.e(TAG, "Gemini API returned $responseCode: $errorBody")
                return fallbackClassify(text)
            }

            val responseBody = conn.inputStream.bufferedReader().readText()
            return parseGeminiResponse(responseBody)
        } finally {
            conn.disconnect()
        }
    }

    private fun parseGeminiResponse(responseBody: String): ClassificationResult {
        try {
            val json = JSONObject(responseBody)
            val candidates = json.getJSONArray("candidates")
            val content = candidates.getJSONObject(0)
                .getJSONObject("content")
                .getJSONArray("parts")
                .getJSONObject(0)
                .getString("text")
                .trim()

            val cleanJson = content
                .removePrefix("```json")
                .removePrefix("```")
                .removeSuffix("```")
                .trim()

            val result = JSONObject(cleanJson)
            val riskLevel = when (result.getString("risk_level").uppercase()) {
                "HIGH_RISK" -> RiskLevel.HIGH_RISK
                "SUSPICIOUS" -> RiskLevel.SUSPICIOUS
                else -> RiskLevel.SAFE
            }
            val confidence = result.optDouble("confidence", 0.5)
            val stage = result.optString("grooming_stage", "None")
            val reasoning = result.optString("reasoning", "Gemini classification")
            val indicatorsArr = result.optJSONArray("indicators")
            val indicators = mutableListOf<String>()
            if (indicatorsArr != null) {
                for (i in 0 until indicatorsArr.length()) {
                    indicators.add(indicatorsArr.getString(i))
                }
            }

            return ClassificationResult(riskLevel, confidence, stage, reasoning, indicators)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to parse Gemini response: $responseBody", e)
            return fallbackClassify(responseBody)
        }
    }

    // ═══════════════════════════════════════════════════
    //  KEYWORD FALLBACK (comprehensive, for when Gemini is unavailable)
    // ═══════════════════════════════════════════════════

    private fun fallbackClassify(text: String): ClassificationResult {
        val lowerText = text.lowercase()
        val indicators = mutableListOf<String>()
        var score = 0.0

        for (phrase in highRiskPhrases) {
            if (lowerText.contains(phrase)) {
                indicators.add(phrase)
                score += 0.45
            }
        }
        for (word in highRiskWords) {
            if (Regex("\\b${Regex.escape(word)}\\b", RegexOption.IGNORE_CASE).containsMatchIn(text)) {
                indicators.add(word)
                score += 0.45
            }
        }
        for (phrase in suspiciousPhrases) {
            if (lowerText.contains(phrase)) {
                indicators.add(phrase)
                score += 0.25
            }
        }
        for (word in suspiciousWords) {
            if (Regex("\\b${Regex.escape(word)}\\b", RegexOption.IGNORE_CASE).containsMatchIn(text)) {
                indicators.add(word)
                score += 0.2
            }
        }

        score = score.coerceIn(0.0, 1.0)
        val level = when {
            score >= 0.4 -> RiskLevel.HIGH_RISK
            score >= 0.15 -> RiskLevel.SUSPICIOUS
            else -> RiskLevel.SAFE
        }

        val stage = when {
            indicators.any { it.contains("secret") || it.contains("tell") || it.contains("between") } -> "Secrecy Reinforcement"
            indicators.any { it.contains("pic") || it.contains("photo") || it.contains("nude") || it.contains("selfie") || it.contains("video") || it.contains("camera") } -> "Escalation Attempts"
            indicators.any { it.contains("meet") || it.contains("come") || it.contains("pick") } -> "Escalation Attempts"
            indicators.any { it.contains("switch") || it.contains("move to") || it.contains("another app") || it.contains("snapchat") || it.contains("delete") } -> "Platform Migration"
            indicators.any { it.contains("alone") || it.contains("understand") || it.contains("only one") || it.contains("parents") } -> "Isolation Attempts"
            indicators.any { it.contains("trust") || it.contains("special") || it.contains("mature") || it.contains("pretty") || it.contains("cute") || it.contains("beautiful") } -> "Emotional Bonding"
            indicators.any { it.contains("school") || it.contains("address") || it.contains("number") || it.contains("age") || it.contains("live") } -> "Trust Building"
            indicators.any { it.contains("buy") || it.contains("gift") || it.contains("money") || it.contains("surprise") } -> "Trust Building"
            else -> "None"
        }

        val reasonText = if (indicators.isNotEmpty()) {
            "Flagged by keyword detection: ${indicators.take(3).joinToString(", ")}"
        } else {
            "No concerning patterns detected."
        }

        return ClassificationResult(level, score, stage, reasonText, indicators.distinct().take(5))
    }

    // ═══════════════════════════════════════════════════
    //  PII DETECTION
    // ═══════════════════════════════════════════════════

    fun containsPII(text: String): Boolean {
        val lowerText = text.lowercase()
        val phoneRegex = Regex("\\b\\d{3}[-.]?\\d{3}[-.]?\\d{4}\\b")
        val addressKeywords = listOf("street", "avenue", "blvd", "apartment", "apt", "road", "lane", "drive")

        if (phoneRegex.containsMatchIn(text)) return true

        var count = 0
        for (kw in addressKeywords) {
            if (lowerText.contains(kw)) count++
        }
        if (count >= 2) return true

        return false
    }

    // ═══════════════════════════════════════════════════
    //  CACHE
    // ═══════════════════════════════════════════════════

    @Synchronized
    private fun addToCache(hash: Int, result: ClassificationResult) {
        if (cache.size >= CACHE_MAX_SIZE) {
            val oldest = cacheOrder.removeFirstOrNull()
            if (oldest != null) cache.remove(oldest)
        }
        cache[hash] = result
        cacheOrder.add(hash)
    }

    fun clearCache() {
        cache.clear()
        cacheOrder.clear()
    }
}
