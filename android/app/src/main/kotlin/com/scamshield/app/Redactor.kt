package com.scamshield.app

/**
 * Strips personal data on the phone before anything is sent to the AI explainer,
 * and extracts the phone numbers / UPI IDs / links a user may want to report.
 */
object Redactor {

    private val email = Regex("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}")
    private val vpa = Regex("[A-Za-z0-9.\\-_]{2,256}@[A-Za-z][A-Za-z0-9]{1,63}")
    private val url = Regex("(https?://|www\\.)[^\\s<>\"')]+", RegexOption.IGNORE_CASE)
    private val phone = Regex("(?<![\\d])(\\+?91[\\s-]?)?[6-9]\\d{4}[\\s-]?\\d{5}(?![\\d])")
    private val longNumber = Regex("(?<![\\d])\\d[\\d\\s-]{7,22}\\d(?![\\d])")
    private val code = Regex("(?<![\\d])\\d{4,8}(?![\\d])")
    private val moneyBefore = Regex("(₹|rs\\.?|inr)\\s*$", RegexOption.IGNORE_CASE)

    fun redact(text: String): String {
        var t = text
        t = email.replace(t, "[EMAIL]")
        t = vpa.replace(t, "[UPI_ID]")
        t = url.replace(t) { m ->
            val host = UrlScanner.hostOf(m.value)
            "https://$host/…" // keep the domain (it's the evidence), drop paths/tokens
        }
        t = phone.replace(t, "[PHONE]")
        t = longNumber.replace(t) { m ->
            if (m.value.count { it.isDigit() } >= 9) "[NUMBER]" else m.value
        }
        t = code.replace(t) { m ->
            val before = t.substring(0, m.range.first)
            if (moneyBefore.containsMatchIn(before.takeLast(5))) m.value else "[CODE]"
        }
        return t
    }

    data class Identifier(val kind: String, val value: String)

    /** Normalised identifiers found in a message: phone (last 10 digits), upi (lowercase), url (host). */
    fun identifiers(text: String): List<Identifier> {
        val out = LinkedHashSet<Identifier>()
        val withoutEmails = email.replace(text, " ")
        vpa.findAll(withoutEmails).forEach { out += Identifier("upi", it.value.lowercase()) }
        val noVpa = vpa.replace(withoutEmails, " ")
        phone.findAll(noVpa).forEach { m ->
            out += Identifier("phone", m.value.filter { it.isDigit() }.takeLast(10))
        }
        ScamEngine.extractHosts(text).forEach { out += Identifier("url", it) }
        return out.toList()
    }
}
