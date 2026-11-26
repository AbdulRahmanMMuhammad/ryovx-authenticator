package com.ryovx.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class A11yPolicyTest {
    @Test
    fun candidateRules() {
        assertTrue(A11yPolicy.candidate("a.b", "com.ryovx.auth", "a.b:id/otp", true, false, true))
        assertFalse(A11yPolicy.candidate(null, "com.ryovx.auth", "x", true, false, true))
        assertFalse(A11yPolicy.candidate("com.ryovx.auth", "com.ryovx.auth", "x", true, false, true))
        assertFalse(A11yPolicy.candidate("a.b", "com.ryovx.auth", null, true, false, true))
        assertFalse(A11yPolicy.candidate("a.b", "com.ryovx.auth", "", true, false, true))
        assertFalse(A11yPolicy.candidate("a.b", "com.ryovx.auth", "x", false, false, true))
        assertFalse(A11yPolicy.candidate("a.b", "com.ryovx.auth", "x", true, true, true))
        assertFalse(A11yPolicy.candidate("a.b", "com.ryovx.auth", "x", true, false, false))
    }

    @Test
    fun sameFieldNeedsPackageAndNonNullId() {
        assertTrue(A11yPolicy.sameField("a.b", "id1", "a.b", "id1"))
        assertFalse(A11yPolicy.sameField("a.b", "id2", "a.b", "id1"))
        assertFalse(A11yPolicy.sameField("a.c", "id1", "a.b", "id1"))
        assertFalse(A11yPolicy.sameField("a.b", "id1", "a.b", null))
        assertFalse(A11yPolicy.sameField("a.b", null, "a.b", null))
        assertFalse(A11yPolicy.sameField(null, "id1", "a.b", "id1"))
    }

    @Test
    fun freshWindow() {
        assertTrue(A11yPolicy.fresh(1000, 1000))
        assertTrue(A11yPolicy.fresh(21_000, 1000))
        assertFalse(A11yPolicy.fresh(21_001, 1000))
        assertFalse(A11yPolicy.fresh(1000, -1))
        assertFalse(A11yPolicy.fresh(500, 1000))
    }
}
