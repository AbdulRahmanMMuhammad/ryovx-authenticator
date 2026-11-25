package com.ryovx.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LockPolicyTest {
    @Test
    fun wipeFromEveryModeKeepsStorageAndModeConsistent() {
        for (prev in listOf("none", "device", "password")) {
            val next = LockPolicy.afterWipe(prev)
            assertEquals(next == "device", LockPolicy.authFor(next))
        }
        assertEquals("none", LockPolicy.afterWipe("none"))
        assertEquals("device", LockPolicy.afterWipe("device"))
        assertEquals("device", LockPolicy.afterWipe("password"))
        assertTrue(LockPolicy.authFor("device"))
        assertFalse(LockPolicy.authFor("none"))
        assertFalse(LockPolicy.authFor("password"))
    }
}
