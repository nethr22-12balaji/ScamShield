package com.scamshield.app

import com.scamshield.app.ScamEngine.Level
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UpiGuardTest {

    private fun pay(p: String, receiving: Boolean = false) = UpiGuard.checkPayee(p, receiving)

    @Test fun normalMerchantIsSafe() {
        val r = pay("upi://pay?pa=bigbasket@icici&pn=BigBasket&mc=5411&am=450&cu=INR")
        assertEquals(Level.SAFE, r.level)
        assertEquals("BigBasket", r.payeeName)
    }

    @Test fun personalFriendIsSafe() {
        assertEquals(Level.SAFE, pay("upi://pay?pa=9876543210@ybl&pn=Ravi Kumar").level)
    }

    @Test fun plainVpaWorks() {
        assertEquals(Level.SAFE, pay("rahul.s@okhdfcbank").level)
    }

    @Test fun receivingModeWithQrIsHighRisk() {
        val r = pay("upi://pay?pa=9876543210@ybl&pn=Buyer&am=5000", receiving = true)
        assertEquals(Level.HIGH_RISK, r.level)
        assertTrue(r.headline.contains("only SENDS", ignoreCase = true))
    }

    @Test fun collectRequestIsHighRisk() {
        assertEquals(Level.HIGH_RISK, pay("upi://collect?pa=9123456780@paytm&pn=Ajay&am=9999").level)
    }

    @Test fun fakeRefundNameOnPersonalAccount() {
        val r = pay("upi://pay?pa=8123456789@ybl&pn=Amazon Refund Support&am=1")
        assertEquals(Level.HIGH_RISK, r.level)
    }

    @Test fun realMerchantWithBrandNameIsFine() {
        // Registered merchant (mc present) must not be flagged as impersonation
        val r = pay("upi://pay?pa=amazonpay@apl&pn=Amazon&mc=5311")
        assertEquals(Level.SAFE, r.level)
    }

    @Test fun unknownHandleIsSuspicious() {
        assertEquals(Level.SUSPICIOUS, pay("pay@scamhandle").level)
    }

    @Test fun garbageIsSuspicious() {
        assertEquals(Level.SUSPICIOUS, pay("hello world").level)
    }

    @Test fun largeAmountIsSuspicious() {
        assertEquals(Level.SUSPICIOUS, pay("upi://pay?pa=9876543210@ybl&pn=Ravi&am=250000").level)
    }

    @Test fun scamNoteIsFlagged() {
        val r = pay("upi://pay?pa=9876543210@ybl&pn=Ravi&tn=pay now or your account will be blocked immediately")
        assertTrue(r.level != Level.SAFE)
    }

    @Test fun parseDecodesName() {
        val p = UpiGuard.parse("upi://pay?pa=x@ybl&pn=Ravi%20Kumar&am=10")
        assertEquals("Ravi Kumar", p.name)
        assertEquals("10", p.amount)
    }

    @Test fun upiScreenRequestWarns() {
        val v = UpiGuard.analyzeUpiScreen("com.google.android.apps.nbu.paisa.user", "Ajay is requesting ₹4,999 from you. Pay")
        assertNotNull(v)
        assertEquals(Level.SUSPICIOUS, v!!.level)
    }

    @Test fun upiScreenOrdinaryDoesNotWarn() {
        assertNull(UpiGuard.analyzeUpiScreen("com.phonepe.app", "Recent transactions. Paid to Swiggy ₹250"))
    }

    @Test fun nonUpiAppIgnored() {
        assertNull(UpiGuard.analyzeUpiScreen("com.whatsapp", "He is requesting ₹5000"))
    }
}
