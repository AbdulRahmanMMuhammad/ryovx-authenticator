package com.ryovx.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PwLockoutTest {
    private class Mem : LockStore {
        var i = 0
        var l = 0L
        override fun getInt(k: String) = i
        override fun getLong(k: String) = l
        override fun put(k: String, i: Int, l: Long) { this.i = i; this.l = l }
    }

    @Test fun fourFailuresDoNotLock() {
        val s = Mem()
        var now = 1_000L
        val lo = PwLockout(s) { now }
        repeat(4) { lo.fail() }
        assertFalse(lo.blocked())
        assertEquals(4, lo.fails)
    }

    @Test fun fifthFailureLocksThirtySecondsAndGrowsToCap() {
        val s = Mem()
        var now = 1_000L
        val lo = PwLockout(s) { now }
        repeat(5) { lo.fail() }
        assertTrue(lo.blocked())
        assertEquals(30L, lo.waitSeconds())
        now += 31_000
        assertFalse(lo.blocked())
        lo.fail()
        assertEquals(60L, lo.waitSeconds())
        repeat(20) { now += 1_000_000; lo.fail() }
        assertEquals(900L, lo.waitSeconds())
    }

    @Test fun sharedStoreSeesFailuresFromAnotherInstance() {
        val s = Mem()
        val a = PwLockout(s) { 5_000L }
        val b = PwLockout(s) { 5_000L }
        repeat(5) { a.fail() }
        assertTrue(b.blocked())
    }

    @Test fun successResets() {
        val s = Mem()
        val lo = PwLockout(s) { 1L }
        repeat(6) { lo.fail() }
        lo.ok()
        assertFalse(lo.blocked())
        assertEquals(0, lo.fails)
    }
}
