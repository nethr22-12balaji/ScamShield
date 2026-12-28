package com.scamshield.app

import java.net.URLDecoder

/**
 * "Scan before you pay": analyses a UPI QR payload / link / VPA, and UPI-app screens.
 * Pure Kotlin (JVM-testable). Everything runs on the device.
 */
object UpiGuard {

    data class Check(val ok: Boolean, val text: String)

    data class Result(
        val level: ScamEngine.Level,
        val headline: String,
        val payeeName: String?,
        val vpa: String?,
        val amount: String?,
        val checks: List<Check>,
    )

    data class Payee(
        val vpa: String?,
        val name: String?,
        val amount: String?,
        val note: String?,
        val merchantCode: String?,
        val isCollect: Boolean,
    )

    private val vpaRegex = Regex("[a-zA-Z0-9.\\-_]{2,256}@[a-zA-Z][a-zA-Z0-9]{1,63}")
    private val mobileVpa = Regex("^\\d{10}@.+")

    private val knownHandles = setOf(
        "okaxis", "okhdfcbank", "okicici", "oksbi", "ybl", "ibl", "axl", "paytm", "ptyes", "pthdfc",
        "ptsbi", "ptaxis", "apl", "upi", "sbi", "icici", "hdfcbank", "axisbank", "kotak", "fbl",
        "rbl", "cnrb", "idfcfirst", "idfcbank", "indus", "aubank", "yesbank", "ippb", "airtel",
        "jio", "freecharge", "okbizaxis", "ikwik", "abfspay", "waicici", "wahdfcbank", "waaxis",
        "wasbi", "jupiteraxis", "slice", "fam", "boi", "pnb", "unionbank", "ubi", "barodampay",
        "canarabank", "centralbank", "iob", "mahb", "federal", "dbs", "hsbc", "citi", "sc",
        "tapicici", "yapl", "naviaxis", "postbank", "psb", "kvb", "tmb", "dlb", "kbl", "equitas",
    )

    /** Names scammers use so a personal account looks official. */
    private val impersonationWords = Regex(
        "refund|customer ?care|support|helpline|help ?desk|kyc|bank|rbi|npci|police|cbi|customs|" +
            "government|govt|electricity|lottery|kbc|prize|reward|cashback|insurance|income ?tax|amazon|flipkart|paytm|phonepe",
        RegexOption.IGNORE_CASE,
    )

    val upiAppPackages = setOf(
        "com.google.android.apps.nbu.paisa.user", // Google Pay
        "com.phonepe.app",
        "net.one97.paytm",
        "in.org.npci.upiapp", // BHIM
        "com.dreamplug.androidapp", // CRED
        "in.amazon.mShop.android.shopping", // Amazon Pay lives inside Amazon
        "com.freecharge.android",
        "com.mobikwik_new",
    )

    // ── Parsing ────────────────────────────────────────────────────────────

    private fun decode(s: String) = try { URLDecoder.decode(s, "UTF-8") } catch (e: Exception) { s }

    fun parse(payload: String): Payee {
        val p = payload.trim()
        if (p.startsWith("upi://", ignoreCase = true)) {
            val action = p.substringAfter("upi://").substringBefore('?').lowercase()
            val q = p.substringAfter('?', "")
            val params = q.split('&').filter { it.contains('=') }.associate {
                it.substringBefore('=').lowercase() to decode(it.substringAfter('='))
            }
            return Payee(
                vpa = params["pa"]?.trim(),
                name = params["pn"]?.trim()?.ifBlank { null },
                amount = params["am"]?.trim()?.ifBlank { null },
                note = params["tn"]?.trim()?.ifBlank { null },
                merchantCode = params["mc"]?.trim()?.ifBlank { null },
                isCollect = action.startsWith("collect"),
            )
        }
        val vpa = vpaRegex.find(p)?.value
        return Payee(vpa, null, null, null, null, false)
    }

    // ── Pre-payment check ──────────────────────────────────────────────────

    /**
     * @param receiving true when the user says they are *receiving* money.
     *   A UPI QR / collect request can only ever take money out, so this is a red flag.
     */
    fun checkPayee(payload: String, receiving: Boolean): Result {
        val payee = parse(payload)
        val checks = ArrayList<Check>()
        var level = ScamEngine.Level.SAFE
        var headline = "No red flags found. Still confirm the name before you pay."

        fun escalate(to: ScamEngine.Level, why: String) {
            checks += Check(false, why)
            if (to.ordinal > level.ordinal) {
                level = to
                headline = why
            }
        }

        val vpa = payee.vpa
        if (vpa == null || !vpaRegex.matches(vpa)) {
            escalate(ScamEngine.Level.SUSPICIOUS, "This doesn't look like a valid UPI ID or QR.")
            return Result(level, headline, payee.name, vpa, payee.amount, checks)
        }
        checks += Check(true, "Valid UPI ID format")

        if (receiving) {
            escalate(
                ScamEngine.Level.HIGH_RISK,
                "STOP: scanning a UPI QR or approving a request only SENDS money. You never need to do this to receive money.",
            )
        }
        if (payee.isCollect) {
            escalate(
                ScamEngine.Level.HIGH_RISK,
                "This is a COLLECT request. It takes money out of your account when you approve it.",
            )
        }

        val handle = vpa.substringAfter('@').lowercase()
        if (handle in knownHandles) checks += Check(true, "Known UPI bank/app handle (@$handle)")
        else escalate(ScamEngine.Level.SUSPICIOUS, "Unusual UPI handle (@$handle). Real handles belong to banks and payment apps.")

        val personal = mobileVpa.matches(vpa)
        val mc = payee.merchantCode
        val merchant = mc != null && mc != "0000"
        if (personal && !merchant) checks += Check(true, "Personal account (a person, not a registered business)")
        if (merchant) checks += Check(true, "Registered merchant account")

        val name = payee.name
        if (name != null && impersonationWords.containsMatchIn(name) && personal && !merchant) {
            escalate(
                ScamEngine.Level.HIGH_RISK,
                "The name says \"$name\" but the money goes to a personal mobile-number account. Real companies and banks don't collect through personal UPI IDs.",
            )
        } else if (name != null && impersonationWords.containsMatchIn(name) && !merchant) {
            escalate(ScamEngine.Level.SUSPICIOUS, "Name claims to be an official or brand account but it is not a registered merchant.")
        } else if (name != null) {
            checks += Check(true, "Payee name: $name")
        }

        payee.amount?.toDoubleOrNull()?.let { amt ->
            if (amt >= 50_000) escalate(ScamEngine.Level.SUSPICIOUS, "Large amount (₹${amt.toLong()}). Be certain who you are paying.")
        }

        payee.note?.let { note ->
            val v = ScamEngine.analyze(note)
            if (v.level != ScamEngine.Level.SAFE) escalate(ScamEngine.Level.SUSPICIOUS, "Payment note looks like a scam: ${v.reasons.firstOrNull() ?: ""}")
        }
        if (name != null) {
            val v = ScamEngine.analyze(name)
            if (v.level == ScamEngine.Level.HIGH_RISK) escalate(ScamEngine.Level.HIGH_RISK, "Payee name looks like a scam: ${v.reasons.firstOrNull() ?: ""}")
        }

        return Result(level, headline, name, vpa, payee.amount, checks)
    }

    // ── On-screen guard inside UPI apps ────────────────────────────────────

    private val requestRegex = Regex(
        "(collect|payment|money) request|requesting (you )?(for )?(₹|rs\\.?|inr)|requested (you )?(for )?(₹|rs\\.?|inr)|" +
            "(₹|rs\\.?)\\s?[\\d,]+\\s+(requested|request from)|wants to collect|has requested|pending request|approve (the )?request",
        RegexOption.IGNORE_CASE,
    )

    /** Returns a warning if the foreground UPI app is showing a request that asks the user to pay. */
    fun analyzeUpiScreen(pkg: String, screenText: String): ScamEngine.Verdict? {
        if (pkg !in upiAppPackages) return null
        if (!requestRegex.containsMatchIn(screenText)) return null
        return ScamEngine.Verdict(
            level = ScamEngine.Level.SUSPICIOUS,
            score = 60,
            type = ScamEngine.ScamType.UPI_COLLECT,
            reasons = listOf(
                "Someone is asking YOU to pay. Approving a request sends money out, it never receives money.",
            ),
        )
    }
}
