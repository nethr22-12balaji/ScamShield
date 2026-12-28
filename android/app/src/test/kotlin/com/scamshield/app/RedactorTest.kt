package com.scamshield.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RedactorTest {
    @Test fun redactsPersonalData() {
        val r = Redactor.redact(
            "Call 98765 43210 or +91-9123456780, pay ravi.k@okaxis, mail me a@b.com, OTP 482913, " +
                "a/c 1234 5678 9012 3456, refund Rs 4999, link https://sbi-kyc.top/u?token=abc123",
        )
        assertFalse(r.contains("98765"))
        assertFalse(r.contains("9123456780"))
        assertFalse(r.contains("ravi.k"))
        assertFalse(r.contains("a@b.com"))
        assertFalse(r.contains("482913"))
        assertFalse(r.contains("3456"))
        assertFalse(r.contains("token"))
        assertTrue(r.contains("Rs 4999")) // amounts are evidence, keep them
        assertTrue(r.contains("sbi-kyc.top"))
        assertTrue(r.contains("[PHONE]") && r.contains("[UPI_ID]") && r.contains("[CODE]"))
    }

    @Test fun extractsIdentifiers() {
        val ids = Redactor.identifiers("Pay to 9876543210@ybl or call +91 98765 43210, visit http://sbi-kyc.top/x")
        assertTrue(ids.contains(Redactor.Identifier("upi", "9876543210@ybl")))
        assertTrue(ids.contains(Redactor.Identifier("phone", "9876543210")))
        assertTrue(ids.contains(Redactor.Identifier("url", "sbi-kyc.top")))
    }

    @Test fun emailIsNotUpi() {
        val ids = Redactor.identifiers("write to help@example.com")
        assertEquals(0, ids.count { it.kind == "upi" })
    }
}
