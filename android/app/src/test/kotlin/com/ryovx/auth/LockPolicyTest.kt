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

class LockTimeoutTest {
    @Test
    fun delaysFailClosed() {
        assertEquals(0L, LockPolicy.delayMs(null))
        assertEquals(0L, LockPolicy.delayMs("now"))
        assertEquals(0L, LockPolicy.delayMs("garbage"))
        assertEquals(0L, LockPolicy.delayMs("-5"))
        assertEquals(0L, LockPolicy.delayMs("99999999"))
        assertEquals(15_000L, LockPolicy.delayMs("15"))
        assertEquals(300_000L, LockPolicy.delayMs("300"))
        assertEquals(-1L, LockPolicy.delayMs("never"))
    }

    @Test
    fun expiryUsesElapsedTime() {
        assertTrue(LockPolicy.expired(15_000L, 15_000L))
        assertFalse(LockPolicy.expired(15_000L, 14_999L))
        assertFalse(LockPolicy.expired(-1L, Long.MAX_VALUE))
        assertTrue(LockPolicy.expired(0L, 0L))
    }
}
