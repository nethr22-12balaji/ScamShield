package com.scamshield.app

/**
 * Lexical phishing-URL checks, ported from the approach Phisherman used (the URL-feature set of the
 * open-source "Phishing Website Detection by Machine Learning Techniques" project: IP host, '@',
 * length, depth, '//' redirection, 'https' in domain, shorteners, '-' in domain), plus India-specific
 * brand-lookalike, punycode, risky-TLD and phishing-path checks.
 *
 * Works on the URL text only: no network lookups, so it runs offline and leaks nothing.
 */
object UrlScanner {

    data class Finding(val weight: Int, val reason: String)

    val shorteners = setOf(
        "bit.ly", "tinyurl.com", "t.co", "cutt.ly", "is.gd", "rb.gy", "goo.gl",
        "shorturl.at", "rebrand.ly", "tiny.cc", "ow.ly", "t.ly", "s.id", "v.gd", "shorte.st", "bl.ink",
    )

    val riskyTlds = setOf(
        "xyz", "top", "click", "icu", "live", "vip", "cfd", "sbs", "buzz",
        "site", "online", "link", "monster", "rest", "cyou", "work", "zip", "shop", "club", "loan", "win",
    )

    /** brand token → registered domains that legitimately own it */
    val brands: Map<String, Set<String>> = mapOf(
        "sbi" to setOf("sbi.co.in", "onlinesbi.sbi", "sbi.bank.in", "sbicard.com", "sbilife.co.in"),
        "hdfc" to setOf("hdfcbank.com", "hdfc.com", "hdfclife.com", "hdfcbank.bank.in"),
        "icici" to setOf("icicibank.com", "icicilombard.com", "iciciprulife.com"),
        "axis" to setOf("axisbank.com", "axis.bank.in"),
        "kotak" to setOf("kotak.com", "kotak.bank.in"),
        "paytm" to setOf("paytm.com", "paytmbank.com"),
        "phonepe" to setOf("phonepe.com"),
        "gpay" to setOf("pay.google.com", "google.com"),
        "npci" to setOf("npci.org.in"),
        "irctc" to setOf("irctc.co.in"),
        "uidai" to setOf("uidai.gov.in"),
        "aadhaar" to setOf("uidai.gov.in"),
        "incometax" to setOf("incometax.gov.in", "incometaxindia.gov.in"),
        "amazon" to setOf("amazon.in", "amazon.com"),
        "flipkart" to setOf("flipkart.com"),
        "jio" to setOf("jio.com", "ril.com"),
        "airtel" to setOf("airtel.in", "airtel.com"),
        "epfo" to setOf("epfindia.gov.in", "epfo.gov.in"),
        "fedex" to setOf("fedex.com"),
        "indiapost" to setOf("indiapost.gov.in"),
        "parivahan" to setOf("parivahan.gov.in"),
        "echallan" to setOf("parivahan.gov.in"),
    )

    private val ipHost = Regex("^\\d{1,3}(\\.\\d{1,3}){3}$")
    private val phishPath = Regex(
        "login|signin|verify|verification|kyc|update|secure|account|banking|wallet|reward|claim|refund|otp|unblock|reactivate",
        RegexOption.IGNORE_CASE,
    )
    private val twoPartSld = setOf("co", "org", "gov", "ac", "nic", "net", "com", "edu", "bank")

    fun hostOf(url: String): String =
        url.lowercase()
            .removePrefix("https://").removePrefix("http://").removePrefix("www.")
            .substringBefore('/').substringBefore('?').substringBefore('#')
            .substringAfterLast('@') // user@host tricks: the real host is after '@'
            .substringBefore(':')
            .trimEnd('.', ',', ')')

    /** Approximate registered domain (handles co.in, gov.in, bank.in, ...). */
    fun registeredDomain(host: String): String {
        val labels = host.split('.')
        if (labels.size <= 2) return host
        val sld = labels[labels.size - 2]
        val tld = labels.last()
        val twoPart = tld.length == 2 && sld in twoPartSld
        return labels.takeLast(if (twoPart) 3 else 2).joinToString(".")
    }

    fun isOfficial(host: String): Boolean {
        val reg = registeredDomain(host)
        return brands.values.any { reg in it || host in it }
    }

    fun analyze(rawUrl: String): List<Finding> {
        val url = rawUrl.trim().trimEnd('.', ',', ')')
        val host = hostOf(url)
        if (!host.contains('.')) return emptyList()
        val reg = registeredDomain(host)
        val tld = host.substringAfterLast('.')
        val official = isOfficial(host)
        val afterScheme = url.substringAfter("://", url)
        val path = afterScheme.substringAfter('/', "")
        val out = ArrayList<Finding>()

        // ── Phisherman's lexical feature set ───────────────────────────────
        if (ipHost.matches(host)) out += Finding(25, "Link points to a raw IP address, not a website name")
        if (afterScheme.substringBefore('/').contains('@')) out += Finding(25, "Link hides its real address after an '@'")
        if (url.length >= 75 && !official) out += Finding(5, "Unusually long link")
        if (path.split('/').count { it.isNotBlank() } >= 5 && !official) out += Finding(5, "Link is buried deep in folders")
        if (url.indexOf("//", startIndex = 8) > 0) out += Finding(15, "Link redirects to another address ('//')")
        if (host.contains("https") || host.contains("http")) out += Finding(20, "Fake 'https' inside the website name")
        if (reg in shorteners || host in shorteners) out += Finding(18, "Shortened link hides the real destination")
        if (reg.substringBefore('.').contains('-') && !official) out += Finding(8, "Hyphenated website name (common in lookalike sites)")

        // ── India-specific additions ───────────────────────────────────────
        if (host.contains("xn--")) out += Finding(30, "Website name uses look-alike characters (punycode)")
        if (tld in riskyTlds) out += Finding(20, "Link uses a domain ending (.$tld) common in scams")
        brands.forEach { (token, owners) ->
            if (host.contains(token) && reg !in owners && host !in owners) {
                out += Finding(35, "Link imitates a trusted brand ($token) but isn't their real site")
            }
        }
        val subLabels = host.removeSuffix(reg).trimEnd('.').split('.').count { it.isNotBlank() }
        if (subLabels >= 3 && !official) out += Finding(10, "Too many sub-parts in the website name")
        if (!official && phishPath.containsMatchIn(path)) out += Finding(12, "Link asks you to log in / verify / claim on an unofficial site")
        if (url.startsWith("http://", ignoreCase = true) && !official && phishPath.containsMatchIn(url)) {
            out += Finding(8, "Insecure (http) page asking for details")
        }
        return out.distinctBy { it.reason }
    }
}
