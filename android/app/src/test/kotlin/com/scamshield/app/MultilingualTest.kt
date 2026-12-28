package com.scamshield.app

import com.scamshield.app.ScamEngine.Level
import com.scamshield.app.ScamEngine.ScamType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class MultilingualTest {
    private fun v(s: String) = ScamEngine.analyze(s)

    // ── Tanglish ───────────────────────────────────────────────────────────
    @Test fun tanglishOtp() {
        val r = v("Sir naan bank la irundhu pesuren, unga OTP sollunga udane")
        assertNotEquals(Level.SAFE, r.level)
        assertEquals(ScamType.OTP_THEFT, r.type)
    }

    @Test fun tanglishKycBlock() {
        assertNotEquals(Level.SAFE, v("Unga account innaikku block aagum. KYC update pannunga: bit.ly/x9k2").level)
    }

    @Test fun tanglishDigitalArrest() {
        val r = v("Naanga CBI. Unga mela case poduvom, arrest pannuvom. Yaarukkum sollatheenga, call cut pannatheenga")
        assertEquals(Level.HIGH_RISK, r.level)
        assertEquals(ScamType.DIGITAL_ARREST, r.type)
    }

    @Test fun tanglishQrRefund() {
        val r = v("Refund varum sir, intha QR scan pannunga, appuram PIN podunga")
        assertNotEquals(Level.SAFE, r.level)
        assertEquals(ScamType.UPI_COLLECT, r.type)
    }

    @Test fun tanglishNormalChat() {
        assertEquals(Level.SAFE, v("Naalaikku birthday ku parisu vaanga porom, nee varuviya?").level)
    }

    // ── Hinglish ───────────────────────────────────────────────────────────
    @Test fun hinglishOtp() {
        assertEquals(ScamType.OTP_THEFT, v("Sir aapka refund process ho raha hai, OTP bata do jaldi").type)
    }

    @Test fun hinglishArrestSecret() {
        val r = v("Aap giraftaar ho jaoge. Kisi ko mat batana aur call mat kaatna")
        assertEquals(Level.HIGH_RISK, r.level)
        assertEquals(ScamType.DIGITAL_ARREST, r.type)
    }

    // ── Hindi script ───────────────────────────────────────────────────────
    @Test fun hindiKyc() {
        assertNotEquals(Level.SAFE, v("प्रिय ग्राहक, आपका खाता आज ब्लॉक हो जाएगा। तुरंत KYC अपडेट करें").level)
    }

    @Test fun hindiArrest() {
        assertEquals(Level.HIGH_RISK, v("आपके नाम पर अरेस्ट वारंट है। किसी को मत बताना, कॉल मत काटें").level)
    }

    @Test fun hindiOtp() {
        assertEquals(ScamType.OTP_THEFT, v("बैंक से बोल रहा हूँ, अपना OTP बताएं").type)
    }

    // ── Tamil script ───────────────────────────────────────────────────────
    @Test fun tamilOtp() {
        assertEquals(ScamType.OTP_THEFT, v("வங்கியிலிருந்து அழைக்கிறோம், உங்கள் OTP சொல்லுங்கள்").type)
    }

    @Test fun tamilArrest() {
        assertEquals(Level.HIGH_RISK, v("உங்கள் மீது கைது வாரண்ட் உள்ளது. யாரிடமும் சொல்ல வேண்டாம்").level)
    }

    @Test fun tamilBlock() {
        assertNotEquals(Level.SAFE, v("உங்கள் கணக்கு இன்றே முடக்கப்படும். உடனே KYC புதுப்பிக்கவும்").level)
    }

    // ── News must not trigger ──────────────────────────────────────────────
    @Test fun englishNewsHeadline() {
        assertEquals(Level.SAFE, v("ED arrests businessman in money laundering case linked to bank fraud").level)
    }

    @Test fun hindiNewsHeadline() {
        assertEquals(Level.SAFE, v("पुलिस ने ठगी के आरोप में तीन लोगों को गिरफ्तार किया").level)
    }

    @Test fun tamilNewsHeadline() {
        assertEquals(Level.SAFE, v("மோசடி வழக்கில் மூவர் கைது செய்யப்பட்டனர்").level)
    }

    @Test fun hinglishNews() {
        assertEquals(Level.SAFE, v("Police ne 5 logon ko giraftaar kiya").level)
    }
}
