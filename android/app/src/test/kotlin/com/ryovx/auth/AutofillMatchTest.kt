package com.ryovx.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutofillMatchTest {
    private val k = ByteArray(10) { 1 }
    private fun acc(i: String, type: String = "totp") = Account(issuer = i, name = "u", secret = k, type = type)

    @Test fun domainMatchesIssuer() {
        val t = AutofillMatch.tokens("com.android.chrome", "login.github.com")
        assertTrue(AutofillMatch.matches("GitHub", "u", t))
        assertFalse(AutofillMatch.matches("Dropbox", "u", t))
    }

    @Test fun packageMatchesIssuer() {
        val t = AutofillMatch.tokens("com.discord", null)
        assertTrue(AutofillMatch.matches("Discord", "u", t))
        assertFalse(AutofillMatch.matches("Git", "u", t))
    }

    @Test fun shortOrBlankIssuerNeverMatches() {
        val t = AutofillMatch.tokens("com.ab.app", "ab.com")
        assertFalse(AutofillMatch.matches("", "u", t))
        assertFalse(AutofillMatch.matches("ab", "u", t))
    }

    @Test fun googleDomainMatches() {
        assertTrue(AutofillMatch.matches("Google", "u", AutofillMatch.tokens(null, "accounts.google.com")))
    }

    @Test fun orderPutsMatchesFirstAndDropsHotpAndSteam() {
        val l = listOf(acc("Zed"), acc("GitHub"), acc("H", "hotp"), acc("Steam", "steam"))
        val (m, o) = AutofillMatch.order(l, AutofillMatch.tokens(null, "github.com"))
        assertEquals(listOf("GitHub"), m.map { it.issuer })
        assertEquals(listOf("Zed"), o.map { it.issuer })
    }

    @Test fun otpFieldHeuristics() {
        assertTrue(AutofillMatch.looksOtp(listOf("smsOTPCode"), null, null, null, false))
        assertTrue(AutofillMatch.looksOtp(emptyList(), "otp_input", null, null, false))
        assertTrue(AutofillMatch.looksOtp(emptyList(), null, "Enter verification code", null, false))
        assertFalse(AutofillMatch.looksOtp(emptyList(), "password", "Password", null, false))
        assertFalse(AutofillMatch.looksOtp(emptyList(), "otp", null, null, true))
        assertFalse(AutofillMatch.looksOtp(emptyList(), "email", "Email", null, false))
    }

    @Test fun languageFallback() {
        assertEquals("en", AutofillText.pick("xx"))
        assertEquals("ja", AutofillText.pick("ja"))
    }
}
