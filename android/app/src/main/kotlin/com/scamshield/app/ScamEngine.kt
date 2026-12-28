package com.scamshield.app

/**
 * On-device, explainable scam detector for Indian SMS / chat / screen text.
 *
 * Pure Kotlin (no Android imports) so it can be unit-tested on the JVM.
 * Text never leaves the device here: every verdict comes with human-readable reasons.
 */
object ScamEngine {

    enum class Level { SAFE, SUSPICIOUS, HIGH_RISK }

    enum class ScamType(val label: String) {
        NONE("None"),
        KYC_FRAUD("Fake KYC / account block"),
        UPI_COLLECT("UPI collect-request / refund trick"),
        OTP_THEFT("OTP / PIN theft"),
        DIGITAL_ARREST("Digital arrest / fake authority"),
        PHISHING_LINK("Phishing link"),
        APK_MALWARE("Malicious APK"),
        LOTTERY_JOB("Lottery / prize / job scam"),
        INVESTMENT("Investment scam"),
        UTILITY_BILL("Fake utility-disconnection"),
    }

    data class Verdict(
        val level: Level,
        val score: Int,
        val type: ScamType,
        val reasons: List<String>,
    ) {
        companion object {
            val SAFE = Verdict(Level.SAFE, 0, ScamType.NONE, emptyList())
        }
    }

    private const val HIGH_THRESHOLD = 55
    private const val SUSPICIOUS_THRESHOLD = 30
    private const val MIN_LENGTH = 8

    private class Signal(
        val regex: Regex,
        val weight: Int,
        val type: ScamType,
        val reason: String,
    )

    private fun sig(pattern: String, weight: Int, type: ScamType, reason: String) =
        Signal(Regex(pattern, setOf(RegexOption.IGNORE_CASE)), weight, type, reason)

    // "do not share your OTP" is what *real* banks say, so negate the verb when it follows a refusal.
    private const val NOT_NEGATED = "(?<!not )(?<!never )(?<!don't )(?<!dont )(?<!na )"

    private val signals = listOf(
        // ── Pressure / urgency ─────────────────────────────────────────────
        sig(
            "\\b(immediately|urgent(ly)?|last (warning|chance|notice)|within \\d+ ?(hours?|hrs|mins?|minutes?)|today itself|turant|jaldi|abhi)\\b",
            12, ScamType.NONE, "Creates urgency to rush you",
        ),
        sig(
            "will be (blocked|suspended|deactivated|disconnected|closed|cancelled|frozen)|(band|block) ho (jayega|jaega|jayenge)",
            15, ScamType.NONE, "Threatens to block or disconnect something",
        ),
        // ── KYC / account ──────────────────────────────────────────────────
        sig(
            "\\bkyc\\b.{0,60}(update|verify|verif|expire|pending|incomplete|karein|karo)|(update|verify|complete).{0,30}\\bkyc\\b",
            25, ScamType.KYC_FRAUD, "Asks you to update/verify KYC",
        ),
        sig(
            "\\b(pan|aadhaar|aadhar)\\b.{0,40}(update|verify|expire|block|link(ed)?|suspend)",
            20, ScamType.KYC_FRAUD, "Asks you to update PAN/Aadhaar details",
        ),
        sig(
            "(account|a/c|card|sim|wallet|upi id|net ?banking).{0,20}(has been |is |will be |is being )?(blocked|suspended|frozen|deactivated|restricted)",
            20, ScamType.KYC_FRAUD, "Claims your account/card/SIM is blocked",
        ),
        // ── OTP / PIN requests ─────────────────────────────────────────────
        sig(
            "$NOT_NEGATED(share|send|tell|give|provide|forward|read out|batao|bhejo)\\s+(me |us |the |your |this |apna |aapka )*(otp|upi pin|pin|cvv|password|card number)",
            40, ScamType.OTP_THEFT, "Asks you to share an OTP / PIN / CVV",
        ),
        sig(
            "enter (your )?(upi )?pin\\b",
            25, ScamType.UPI_COLLECT, "Asks you to enter your UPI PIN",
        ),
        // ── UPI collect / receive-money tricks ─────────────────────────────
        sig(
            "collect request|payment request|money request|approve (the |this )?(request|payment).{0,30}(receive|get|refund|credit)",
            35, ScamType.UPI_COLLECT, "Mentions approving a request to 'receive' money (approving pays them)",
        ),
        sig(
            "(to|and) (receive|get|claim|accept) (your )?(money|payment|refund|cashback|amount).{0,40}(pin|scan|approve|accept)",
            40, ScamType.UPI_COLLECT, "You never need a PIN or QR scan to receive money",
        ),
        sig(
            "scan (this |the |my )?qr.{0,40}(receive|refund|cashback|get money|credit)",
            55, ScamType.UPI_COLLECT, "QR codes only send money; scanning won't receive it",
        ),
        sig(
            "\\b(refund|cashback|reward points?)\\b.{0,40}(pin|scan|click|link|approve)",
            15, ScamType.UPI_COLLECT, "Refund/cashback bait tied to an action",
        ),
        // ── Digital arrest / fake authority ────────────────────────────────
        sig(
            "digital[- ]arrest|arrest warrant|money laundering|narcotics|(drugs?|illegal items?|passport).{0,40}(found|seized|in (your )?parcel|in (your )?package)",
            25, ScamType.DIGITAL_ARREST, "Threatens arrest or a criminal case",
        ),
        sig(
            "\\b(cbi|ncb|enforcement directorate|trai|cyber ?crime|customs|fedex|dhl)\\b.{0,60}(case|notice|warrant|complaint|investigation|parcel|seized|illegal)",
            35, ScamType.DIGITAL_ARREST, "Claims to be a government agency or courier with a case against you",
        ),
        sig(
            "(do not|don't|dont) (disconnect|cut) (the )?(call|video)|(do not|don't|dont) (tell|inform) (anyone|your family|family|police)",
            40, ScamType.DIGITAL_ARREST, "Tells you to stay on the call or keep it secret",
        ),
        sig(
            "supreme court (order|notice|warrant)|high court (order|notice)|(rbi|cbi|ed) (order|notice|letter)",
            20, ScamType.DIGITAL_ARREST, "Claims a court/agency order was issued against you",
        ),
        // ── Prizes, jobs, investments, utilities ───────────────────────────
        sig(
            "lottery|lucky draw|you (have|'ve) won|\\bkbc\\b|prize money|claim your (reward|prize|gift)",
            30, ScamType.LOTTERY_JOB, "Claims you won a prize",
        ),
        sig(
            "work from home.{0,60}(earn|₹|rs\\.?|income)|part[- ]time (job|work).{0,60}(earn|₹|rs\\.?|income|daily)|daily (income|earning).{0,20}(₹|rs)",
            30, ScamType.LOTTERY_JOB, "Too-good-to-be-true job offer",
        ),
        sig(
            "guaranteed (returns?|profits?)|double your money|(\\d+ ?%|\\d+x) (returns?|profit).{0,30}(daily|weekly|guaranteed)|vip (trading |stock )?(group|channel)|insider (tips?|info)",
            35, ScamType.INVESTMENT, "Promises guaranteed or unusually high returns",
        ),
        sig(
            "electricity.{0,50}(disconnect|cut|tonight|not updated)|(power|bill).{0,40}(will be )?(disconnected|cut) (tonight|today)",
            35, ScamType.UTILITY_BILL, "Claims your electricity will be cut tonight",
        ),

        // ── Tanglish (Tamil in English letters) ───────────────────────────
        sig(
            "\\b(udane|udanadiyaga|udanae|seekiram|innaikku ?kulla|ippove)\\b",
            12, ScamType.NONE, "Creates urgency to rush you",
        ),
        sig(
            "block (aagum|aayidum|pannuvom|panniduvom)|(cut|disconnect|suspend) (aagum|aayidum|pannuvom)|account (close|freeze) (aagum|pannuvom)",
            15, ScamType.NONE, "Threatens to block or disconnect something",
        ),
        sig(
            "\\b(otp|pin|cvv)\\b.{0,20}(sollunga|sollu|solunga|anuppunga|anupunga|kudunga|kodunga|share pannunga|type pannunga)",
            40, ScamType.OTP_THEFT, "Asks you to share an OTP / PIN / CVV",
        ),
        sig(
            "\\bkyc\\b.{0,30}(pannunga|panna|panni|mudikkalai|pending)",
            25, ScamType.KYC_FRAUD, "Asks you to update/verify KYC",
        ),
        sig(
            "arrest (pannuvom|panniduvom|aaguveenga|aavinga)|warrant (irukku|vandhirukku)|jail(ku)? (poveenga|anuppuvom)|case (poduvom|pottuduvom)",
            40, ScamType.DIGITAL_ARREST, "Threatens arrest or a criminal case",
        ),
        sig(
            "yaar(ukkum|kittayum|kitteyum) (sollatheenga|solladhinga|sollakoodathu|sollaadheenga)|(call|phone|video)(-| )?(ah |a )?(cut|disconnect) (pannatheenga|pannadhinga|pannakoodathu)",
            40, ScamType.DIGITAL_ARREST, "Tells you to stay on the call or keep it secret",
        ),
        sig(
            "(qr|scan).{0,30}(pannunga|pannu|panna).{0,30}(panam|paisa|refund|cashback|varum)|(panam|paisa|refund|cashback).{0,30}(varum|vara|anuppuren).{0,40}(pin|qr|scan|approve)",
            50, ScamType.UPI_COLLECT, "You never need a PIN or QR scan to receive money",
        ),
        sig(
            "link(-| )?(ah |a |la |le )?(click|open) (pannunga|pannu|panni)|intha link",
            10, ScamType.PHISHING_LINK, "Pushes you to click a link",
        ),
        sig(
            "prize (vizhundhirukku|vizhunthirukku|kidaichirukku)|jeyichirukeenga|lucky (draw|winner) (aagi|aayiteenga)",
            30, ScamType.LOTTERY_JOB, "Claims you won a prize",
        ),
        // ── More Hinglish ──────────────────────────────────────────────────
        sig(
            "\\b(otp|pin|cvv)\\b.{0,15}(batao|bata do|bataiye|bhejo|bhej do|share karo|share kijiye|de do|dijiye)",
            40, ScamType.OTP_THEFT, "Asks you to share an OTP / PIN / CVV",
        ),
        sig(
            "kisi ko (mat|na) (batana|batayein|bolna)|(call|phone|video) (mat|na) (kaatna|kaatein|kato|band karna)",
            40, ScamType.DIGITAL_ARREST, "Tells you to stay on the call or keep it secret",
        ),
        sig(
            "giraftaar|giraftar|arrest ho (jaoge|jayenge|jaenge)|case (darj|register) (ho|kiya)|jail (jaoge|bhej)",
            25, ScamType.DIGITAL_ARREST, "Threatens arrest or a criminal case",
        ),
        sig(
            "(paise|paisa|refund|cashback).{0,30}(milenge|bhej raha|bhej rahe|aayega|aa jayega).{0,40}(pin|qr|scan|approve)",
            50, ScamType.UPI_COLLECT, "You never need a PIN or QR scan to receive money",
        ),
        sig(
            "lottery lagi|lucky draw (mein|me) (jeete|jeeta)|aapne jeeta|inaam (jeeta|mila|laga)",
            30, ScamType.LOTTERY_JOB, "Claims you won a prize",
        ),
        // ── Hindi script ───────────────────────────────────────────────────
        sig("तुरंत|फ़ौरन|फौरन|आज ही|अंतिम चेतावनी", 12, ScamType.NONE, "Creates urgency to rush you"),
        sig("(ब्लॉक|बंद|निलंबित) (हो जाएगा|हो जायेगा|कर दिया जाएगा)", 15, ScamType.NONE, "Threatens to block or disconnect something"),
        sig("(OTP|ओटीपी|पिन|PIN).{0,20}(बताएं|बताइए|बताओ|भेजें|भेजो|शेयर करें)", 40, ScamType.OTP_THEFT, "Asks you to share an OTP / PIN / CVV"),
        sig("(केवाईसी|KYC).{0,30}(अपडेट|सत्यापन|पूरा करें)", 25, ScamType.KYC_FRAUD, "Asks you to update/verify KYC"),
        sig("गिरफ्तार|गिरफ़्तार|डिजिटल अरेस्ट|अरेस्ट वारंट|मनी लॉन्ड्रिंग", 25, ScamType.DIGITAL_ARREST, "Threatens arrest or a criminal case"),
        sig("किसी को (मत|न) (बताना|बताएं)|कॉल (मत|न) (काटें|काटना)", 40, ScamType.DIGITAL_ARREST, "Tells you to stay on the call or keep it secret"),
        sig("लॉटरी|आपने जीता|इनाम (जीता|मिला)", 30, ScamType.LOTTERY_JOB, "Claims you won a prize"),
        sig("बिजली.{0,40}(कट|काट|बंद).{0,20}(आज रात|आज)", 35, ScamType.UTILITY_BILL, "Claims your electricity will be cut tonight"),
        // ── Tamil script ───────────────────────────────────────────────────
        sig("உடனே|உடனடியாக|இன்றே|கடைசி எச்சரிக்கை", 12, ScamType.NONE, "Creates urgency to rush you"),
        sig("முடக்கப்படும்|பிளாக் (ஆகும்|செய்யப்படும்)|துண்டிக்கப்படும்", 15, ScamType.NONE, "Threatens to block or disconnect something"),
        sig("(OTP|ஓடிபி|PIN|பின்).{0,20}(சொல்லுங்கள்|சொல்லுங்க|அனுப்புங்கள்|பகிருங்கள்|கொடுங்கள்)", 40, ScamType.OTP_THEFT, "Asks you to share an OTP / PIN / CVV"),
        sig("(KYC|கேஒய்சி).{0,30}(புதுப்பி|அப்டேட்|சரிபார்)", 25, ScamType.KYC_FRAUD, "Asks you to update/verify KYC"),
        sig("கைது|டிஜிட்டல் அரெஸ்ட்|வாரண்ட்|பணமோசடி வழக்கு", 25, ScamType.DIGITAL_ARREST, "Threatens arrest or a criminal case"),
        sig("யாரிடமும் (சொல்ல|கூற)|அழைப்பை (துண்டிக்க|கட் செய்ய)", 40, ScamType.DIGITAL_ARREST, "Tells you to stay on the call or keep it secret"),
        sig("லாட்டரி|நீங்கள் வென்றீர்கள்|பரிசு (விழுந்துள்ளது|கிடைத்துள்ளது)", 30, ScamType.LOTTERY_JOB, "Claims you won a prize"),
        sig("மின்(சாரம்| இணைப்பு).{0,40}(துண்டி|கட்).{0,20}(இன்றிரவு|இன்று)", 35, ScamType.UTILITY_BILL, "Claims your electricity will be cut tonight"),
    )

    // ── Links ──────────────────────────────────────────────────────────────

    private val urlRegex = Regex(
        "(https?://[^\\s<>\"')]+|www\\.[^\\s<>\"')]+|\\b[a-z0-9-]+(\\.[a-z0-9-]+)*\\.(?:ly|gl|co|me|xyz|top|click|icu|live|vip|cfd|sbs|buzz|site|online|link|info|apk)/[^\\s<>\"')]*)",
        RegexOption.IGNORE_CASE,
    )

    fun extractHosts(text: String): List<String> =
        urlRegex.findAll(text).map { UrlScanner.hostOf(it.value) }.filter { it.contains('.') }.toList()

    fun registeredDomain(host: String): String = UrlScanner.registeredDomain(host)

    fun extractUrls(text: String): List<String> = urlRegex.findAll(text).map { it.value }.toList()

    private val apkRegex = Regex("\\.apk\\b|\\bapk\\b.{0,30}(install|download)", RegexOption.IGNORE_CASE)
    private val secondPerson = Regex(
        "\\b(you|your|you're|aap|aapka|aapke|aapko|tum|tumhara|unga|ungal|ungaloda|neenga|ninga|ungalukku)\\b|आप|आपके|आपका|आपको|तुम|உங்கள்|நீங்கள்|உங்களுக்கு",
        RegexOption.IGNORE_CASE,
    )
    private val doNotShare = Regex("(do not|don't|never|dont) share", RegexOption.IGNORE_CASE)

    // ── Public API ─────────────────────────────────────────────────────────

    fun analyze(raw: String): Verdict {
        val text = raw.trim()
        if (text.length < MIN_LENGTH) return Verdict.SAFE

        var score = 0
        val reasons = LinkedHashSet<String>()
        val byType = HashMap<ScamType, Int>()

        fun add(weight: Int, type: ScamType, reason: String) {
            score += weight
            reasons += reason
            if (type != ScamType.NONE) byType.merge(type, weight, Int::plus)
        }

        for (s in signals) if (s.regex.containsMatchIn(text)) add(s.weight, s.type, s.reason)

        val hosts = extractHosts(text)
        for (url in extractUrls(text)) {
            for (f in UrlScanner.analyze(url)) add(f.weight, ScamType.PHISHING_LINK, f.reason)
        }
        if (apkRegex.containsMatchIn(text)) add(55, ScamType.APK_MALWARE, "Pushes an APK install (can read your OTPs)")

        // Real bank messages say "do not share" and carry no links: dampen so we don't cry wolf.
        if (doNotShare.containsMatchIn(text) && hosts.isEmpty()) score -= 25

        // Arrest/case words also appear in news. They count fully only when aimed at YOU.
        if ((byType[ScamType.DIGITAL_ARREST] ?: 0) > 0 && secondPerson.containsMatchIn(text)) {
            add(20, ScamType.DIGITAL_ARREST, "Says YOU are the one in trouble")
        }

        // A link plus a threat/urgency is the classic smishing shape.
        val hasLink = hosts.isNotEmpty()
        val hasPressure = reasons.any { it.startsWith("Creates urgency") || it.startsWith("Threatens to block") }
        if (hasLink && hasPressure) score += 15

        score = score.coerceIn(0, 100)
        if (score < SUSPICIOUS_THRESHOLD) return Verdict.SAFE

        val type = byType.maxByOrNull { it.value }?.key ?: ScamType.NONE
        val level = if (score >= HIGH_THRESHOLD) Level.HIGH_RISK else Level.SUSPICIOUS
        return Verdict(level, score, type, reasons.toList())
    }

    // ── Sensitive data a user might be typing into a chat box ──────────────

    private val aadhaar = Regex("\\b\\d{4}[ -]?\\d{4}[ -]?\\d{4}\\b")
    private val card = Regex("\\b\\d{4}[ -]?\\d{4}[ -]?\\d{4}[ -]?\\d{4}\\b")
    private val pan = Regex("\\b[A-Z]{5}\\d{4}[A-Z]\\b")
    private val upiPinOtp = Regex("\\b(otp|pin|cvv)\\b\\D{0,12}\\d{4,8}\\b", RegexOption.IGNORE_CASE)

    fun containsSensitiveInput(text: String): Boolean =
        card.containsMatchIn(text) || aadhaar.containsMatchIn(text) ||
            pan.containsMatchIn(text) || upiPinOtp.containsMatchIn(text)
}
