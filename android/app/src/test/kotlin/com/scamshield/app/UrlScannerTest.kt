package com.scamshield.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class UrlScannerTest {
    private fun reasons(u: String) = UrlScanner.analyze(u).map { it.reason }
    private fun score(u: String) = UrlScanner.analyze(u).sumOf { it.weight }

    @Test fun atSignTrick() {
        assertTrue(reasons("https://www.sbi.co.in@evil-login.top/verify").any { it.contains("'@'") })
        assertEquals("evil-login.top", UrlScanner.hostOf("https://www.sbi.co.in@evil-login.top/verify"))
    }

    @Test fun ipHost() = assertTrue(reasons("http://192.168.4.20/kyc/update").any { it.contains("raw IP") })

    @Test fun redirect() = assertTrue(reasons("https://example.com//https://phish.xyz").any { it.contains("redirects") })

    @Test fun httpsInDomain() = assertTrue(reasons("http://https-hdfcbank-secure.com/login").any { it.contains("Fake 'https'") })

    @Test fun punycode() = assertTrue(reasons("https://xn--pypal-4ve.com/login").any { it.contains("punycode") })

    @Test fun brandLookalike() {
        assertTrue(score("https://sbi-kyc-update.online/verify") >= 55)
    }

    @Test fun echallanLookalike() {
        assertTrue(reasons("https://echallan-parivahan.site/pay").any { it.contains("trusted brand") })
    }

    @Test fun officialSitesClean() {
        assertEquals(0, score("https://www.onlinesbi.sbi/personal/login"))
        assertEquals(0, score("https://www.hdfcbank.com/personal/pay/cards/credit-cards/regalia"))
        assertEquals(0, score("https://parivahan.gov.in/rcdlstatus/"))
        assertEquals(0, score("https://www.amazon.in/gp/your-account/order-history"))
    }

    @Test fun ordinarySiteClean() {
        assertTrue(score("https://www.thehindu.com/news/national/article123.ece") < 30)
    }

    @Test fun shortener() = assertTrue(reasons("https://bit.ly/3abcXY").any { it.contains("Shortened") })
}
