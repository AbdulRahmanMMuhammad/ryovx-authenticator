package com.ryovx.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NoteTest {
    private val key = "12345678901234567890".toByteArray()

    @Test fun noteRoundTrips() {
        val a = Account(issuer = "A", name = "b", secret = key, note = "work laptop")
        val back = Codec.fromJson(Codec.toJson(listOf(a)))
        assertEquals("work laptop", back.single().note)
    }

    @Test fun emptyNoteIsNotWritten() {
        val json = String(Codec.toJson(listOf(Account(issuer = "A", name = "b", secret = key))), Charsets.UTF_8)
        assertFalse(json.contains("\"note\""))
    }

    @Test fun oldVaultWithoutNoteStillLoads() {
        val old = "{\"v\":3,\"accounts\":[{\"id\":\"x\",\"issuer\":\"A\",\"name\":\"b\",\"secret\":\"GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ\",\"algo\":\"SHA1\",\"digits\":6,\"period\":30,\"type\":\"totp\",\"counter\":0,\"tags\":[\"t\"]}]}"
        val l = Codec.fromJson(old.toByteArray(Charsets.UTF_8))
        assertEquals("", l.single().note)
        assertEquals(listOf("t"), l.single().tags)
    }

    @Test fun longNoteIsCapped() {
        val a = Account(issuer = "A", name = "b", secret = key, note = "x".repeat(900))
        assertTrue(Codec.fromJson(Codec.toJson(listOf(a))).single().note.length <= 500)
    }
}
