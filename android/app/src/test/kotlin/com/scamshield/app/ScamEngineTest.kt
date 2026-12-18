package com.scamshield.app

import com.scamshield.app.ScamEngine.Level
import com.scamshield.app.ScamEngine.ScamType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ScamEngineTest {

    private fun level(s: String) = ScamEngine.analyze(s).level
    private fun type(s: String) = ScamEngine.analyze(s).type

    // ── Must flag ──────────────────────────────────────────────────────────

    @Test fun fakeKycWithLink() {
        val m = "Dear customer, your SBI account will be blocked today. Update KYC immediately: http://sbi-kyc-update.xyz/login"
        assertEquals(Level.HIGH_RISK, level(m))
        assertTrue(type(m) == ScamType.PHISHING_LINK || type(m) == ScamType.KYC_FRAUD)
    }

    @Test fun kycWithoutLinkStillSuspicious() {
        assertTrue(level("Your KYC is pending. Update KYC within 24 hours or account will be blocked") != Level.SAFE)
    }

    @Test fun hinglishKyc() {
        assertTrue(level("Aapka account band ho jayega. KYC update karein turant: bit.ly/3xYz12") != Level.SAFE)
    }

    @Test fun upiCollectTrick() {
        val m = "Sir I am sending your payment. Approve the request and enter UPI PIN to receive money"
        assertEquals(Level.HIGH_RISK, level(m))
        assertEquals(ScamType.UPI_COLLECT, type(m))
    }

    @Test fun qrToReceive() {
        val m = "Scan this QR to receive your refund of Rs 4999"
        assertEquals(Level.HIGH_RISK, level(m))
        assertEquals(ScamType.UPI_COLLECT, type(m))
    }

    @Test fun otpRequest() {
        val m = "I am calling from bank, please share your OTP to stop the transaction"
        assertEquals(ScamType.OTP_THEFT, type(m))
        assertTrue(level(m) != Level.SAFE)
    }

    @Test fun digitalArrest() {
        val m = "This is CBI. A parcel in your name has drugs seized by customs. Arrest warrant issued. Do not disconnect the video call and do not tell anyone."
        assertEquals(Level.HIGH_RISK, level(m))
        assertEquals(ScamType.DIGITAL_ARREST, type(m))
    }

    @Test fun apkInstall() {
        val m = "RTO challan pending. Download RTO_Challan.apk and install to pay fine"
        assertEquals(Level.HIGH_RISK, level(m))
        assertEquals(ScamType.APK_MALWARE, type(m))
    }

    @Test fun lotteryScam() {
        assertTrue(level("Congratulations! You have won KBC lottery prize money Rs 25,00,000. Claim your prize now") != Level.SAFE)
    }

    @Test fun electricityScam() {
        assertTrue(level("Your electricity will be disconnected tonight at 9:30 pm as bill is not updated. Call 98xxxxxx immediately") != Level.SAFE)
    }

    @Test fun investmentScam() {
        assertTrue(level("Join our VIP trading group, guaranteed returns 30% weekly") != Level.SAFE)
    }

    @Test fun lookalikeBrandDomain() {
        val v = ScamEngine.analyze("Your HDFC rewards expire today, redeem at https://hdfc-rewards-points.top/claim now")
        assertEquals(Level.HIGH_RISK, v.level)
        assertTrue(v.reasons.any { it.contains("imitates a trusted brand") })
    }

    // ── Must NOT flag (false positives destroy trust) ──────────────────────

    @Test fun realOtpSms() {
        assertEquals(Level.SAFE, level("123456 is your OTP for login to HDFC Bank NetBanking. Do not share this OTP with anyone. Valid for 10 minutes."))
    }

    @Test fun realDebitAlert() {
        assertEquals(Level.SAFE, level("Rs 1,250.00 debited from A/c XX4821 on 18-12-26 to VPA swiggy@icici. UPI Ref 436281900123. Not you? Call 1800 1080"))
    }

    @Test fun realBankWarning() {
        assertEquals(Level.SAFE, level("SBI never asks for your PIN, OTP or CVV. Do not share them with anyone. -SBI"))
    }

    @Test fun officialBankLink() {
        assertEquals(Level.SAFE, level("Your HDFC Bank statement is ready. View at https://www.hdfcbank.com/statements"))
    }

    @Test fun ordinaryChat() {
        assertEquals(Level.SAFE, level("Hey are we meeting for lunch tomorrow? Let me know by evening"))
    }

    @Test fun deliverySms() {
        assertEquals(Level.SAFE, level("Your Amazon order #407-1234567 is out for delivery today. Track at https://www.amazon.in/track"))
    }

    @Test fun shortTextIgnored() {
        assertEquals(Level.SAFE, level("ok"))
    }

    // ── Helpers ────────────────────────────────────────────────────────────

    @Test fun registeredDomain() {
        assertEquals("sbi.co.in", ScamEngine.registeredDomain("retail.sbi.co.in"))
        assertEquals("evil.xyz", ScamEngine.registeredDomain("login.sbi.evil.xyz"))
    }

    @Test fun sensitiveInput() {
        assertTrue(ScamEngine.containsSensitiveInput("my aadhaar is 1234 5678 9012"))
        assertTrue(ScamEngine.containsSensitiveInput("otp 482913"))
        assertTrue(!ScamEngine.containsSensitiveInput("see you at 5"))
    }
}
