package com.scamshield.app

import android.content.Context

/** Localised text for the on-screen warning banner (English, Hindi, Tamil). */
object BannerText {

    fun language(context: Context): String {
        // Flutter's shared_preferences plugin stores keys with a "flutter." prefix.
        val p = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return p.getString("flutter.lang", "en") ?: "en"
    }

    data class Text(val title: String, val advice: String)

    private val titles = mapOf(
        "en" to ("Likely scam" to "Be careful"),
        "hi" to ("यह स्कैम हो सकता है" to "सावधान रहें"),
        "ta" to ("இது மோசடியாக இருக்கலாம்" to "எச்சரிக்கையாக இருங்கள்"),
    )

    private val advice: Map<ScamEngine.ScamType, Map<String, String>> = mapOf(
        ScamEngine.ScamType.UPI_COLLECT to mapOf(
            "en" to "Approving a request or scanning a QR sends money OUT. Don't enter your UPI PIN to receive money.",
            "hi" to "रिक्वेस्ट मंज़ूर करने या QR स्कैन करने से पैसे आपके खाते से जाते हैं। पैसे पाने के लिए UPI PIN कभी न डालें।",
            "ta" to "கோரிக்கையை ஏற்பது அல்லது QR ஸ்கேன் செய்வது உங்கள் பணத்தை அனுப்பும். பணம் பெற UPI PIN உள்ளிடாதீர்கள்.",
        ),
        ScamEngine.ScamType.DIGITAL_ARREST to mapOf(
            "en" to "No agency arrests people over calls or video. Hang up, don't pay, tell your family, call 1930.",
            "hi" to "कोई भी एजेंसी कॉल या वीडियो पर गिरफ्तार नहीं करती। फ़ोन काटें, पैसे न दें, परिवार को बताएं, 1930 पर कॉल करें।",
            "ta" to "எந்த நிறுவனமும் அழைப்பு அல்லது வீடியோவில் கைது செய்யாது. அழைப்பை துண்டியுங்கள், பணம் தராதீர்கள், குடும்பத்திடம் சொல்லுங்கள், 1930 அழையுங்கள்.",
        ),
        ScamEngine.ScamType.OTP_THEFT to mapOf(
            "en" to "Never share an OTP, PIN or CVV with anyone, not even \"bank staff\".",
            "hi" to "OTP, PIN या CVV किसी को न बताएं, \"बैंक कर्मचारी\" को भी नहीं।",
            "ta" to "OTP, PIN, CVV ஆகியவற்றை யாருடனும் பகிராதீர்கள், \"வங்கி ஊழியர்\" என்றாலும் கூட.",
        ),
        ScamEngine.ScamType.APK_MALWARE to mapOf(
            "en" to "Don't install apps sent in chats. They can read your OTPs and empty your account.",
            "hi" to "चैट में आए ऐप इंस्टॉल न करें। वे आपके OTP पढ़कर खाता खाली कर सकते हैं।",
            "ta" to "அரட்டையில் வந்த ஆப்களை நிறுவாதீர்கள். அவை OTP-ஐ படித்து கணக்கை காலி செய்யும்.",
        ),
        ScamEngine.ScamType.KYC_FRAUD to mapOf(
            "en" to "Banks don't block accounts through SMS links. Don't click. Use your bank's official app.",
            "hi" to "बैंक SMS लिंक से खाता ब्लॉक नहीं करते। क्लिक न करें। बैंक के आधिकारिक ऐप का उपयोग करें।",
            "ta" to "வங்கிகள் SMS இணைப்பு மூலம் கணக்கை முடக்காது. கிளிக் செய்யாதீர்கள். வங்கியின் அதிகாரப்பூர்வ ஆப்பை பயன்படுத்துங்கள்.",
        ),
        ScamEngine.ScamType.PHISHING_LINK to mapOf(
            "en" to "Don't open this link or enter any details. Type the official website yourself.",
            "hi" to "यह लिंक न खोलें और कोई जानकारी न डालें। आधिकारिक वेबसाइट खुद टाइप करें।",
            "ta" to "இந்த இணைப்பை திறக்காதீர்கள், விவரங்களை உள்ளிடாதீர்கள். அதிகாரப்பூர்வ இணையதளத்தை நீங்களே தட்டச்சு செய்யுங்கள்.",
        ),
    )

    private val fallbackAdvice = mapOf(
        "en" to "Don't click links, call back, or pay. Check with the real organisation through its official app.",
        "hi" to "लिंक पर क्लिक, कॉल बैक या भुगतान न करें। असली संस्था से उसके आधिकारिक ऐप से पुष्टि करें।",
        "ta" to "இணைப்பை கிளிக் செய்யாதீர்கள், திரும்ப அழைக்காதீர்கள், பணம் செலுத்தாதீர்கள். அதிகாரப்பூர்வ ஆப் மூலம் சரிபார்க்கவும்.",
    )

    fun compose(type: ScamEngine.ScamType, high: Boolean, lang: String): Text {
        val l = if (lang in titles) lang else "en"
        val (likely, careful) = titles.getValue(l)
        val adv = advice[type]?.get(l) ?: fallbackAdvice.getValue(l)
        return Text(if (high) likely else careful, adv)
    }

    fun okLabel(lang: String) = when (lang) { "hi" -> "समझ गया"; "ta" -> "புரிந்தது"; else -> "OK, got it" }
    fun callLabel(lang: String) = when (lang) { "hi" -> "1930 पर कॉल करें"; "ta" -> "1930 அழை"; else -> "Call 1930" }
    fun typeLabel(type: ScamEngine.ScamType, lang: String): String = when (lang) {
        "hi" -> when (type) {
            ScamEngine.ScamType.UPI_COLLECT -> "UPI रिक्वेस्ट ठगी"
            ScamEngine.ScamType.DIGITAL_ARREST -> "डिजिटल अरेस्ट"
            ScamEngine.ScamType.OTP_THEFT -> "OTP/PIN चोरी"
            ScamEngine.ScamType.APK_MALWARE -> "खतरनाक APK"
            ScamEngine.ScamType.KYC_FRAUD -> "फ़र्ज़ी KYC"
            ScamEngine.ScamType.PHISHING_LINK -> "फ़िशिंग लिंक"
            ScamEngine.ScamType.LOTTERY_JOB -> "लॉटरी/जॉब ठगी"
            ScamEngine.ScamType.INVESTMENT -> "निवेश ठगी"
            ScamEngine.ScamType.UTILITY_BILL -> "बिजली बिल ठगी"
            else -> "संदिग्ध संदेश"
        }
        "ta" -> when (type) {
            ScamEngine.ScamType.UPI_COLLECT -> "UPI கோரிக்கை மோசடி"
            ScamEngine.ScamType.DIGITAL_ARREST -> "டிஜிட்டல் அரெஸ்ட்"
            ScamEngine.ScamType.OTP_THEFT -> "OTP/PIN திருட்டு"
            ScamEngine.ScamType.APK_MALWARE -> "ஆபத்தான APK"
            ScamEngine.ScamType.KYC_FRAUD -> "போலி KYC"
            ScamEngine.ScamType.PHISHING_LINK -> "ஃபிஷிங் இணைப்பு"
            ScamEngine.ScamType.LOTTERY_JOB -> "லாட்டரி/வேலை மோசடி"
            ScamEngine.ScamType.INVESTMENT -> "முதலீட்டு மோசடி"
            ScamEngine.ScamType.UTILITY_BILL -> "மின் கட்டண மோசடி"
            else -> "சந்தேகத்திற்குரிய செய்தி"
        }
        else -> type.label
    }
}
