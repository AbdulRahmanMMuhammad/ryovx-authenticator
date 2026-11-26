package com.ryovx.auth

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PlainFormatsTest {
    private val key = "12345678901234567890".toByteArray()
    private val list = listOf(
        Account(issuer = "Acme", name = "bob", secret = key, digits = 8, period = 60, note = "n", tags = listOf("★", "Work")),
        Account(issuer = "H", name = "h", secret = key, type = "hotp", counter = 7),
        Account(issuer = "Steam", name = "s", secret = key, type = "steam"),
    )

    @Test fun aegisHasEntriesAndSkipsSteam() {
        val j = JSONObject(String(PlainFormats.build("aegis", list)!!))
        val e = j.getJSONObject("db").getJSONArray("entries")
        assertEquals(3, e.length())
        assertEquals(Base32.encode(key), e.getJSONObject(0).getJSONObject("info").getString("secret"))
        assertTrue(e.getJSONObject(0).getBoolean("favorite"))
        assertEquals(7, e.getJSONObject(1).getJSONObject("info").getInt("counter"))
    }

    @Test fun twofasShape() {
        val j = JSONObject(String(PlainFormats.build("2fas", list)!!))
        val s = j.getJSONArray("services")
        assertEquals(2, s.length())
        assertEquals("TOTP", s.getJSONObject(0).getJSONObject("otp").getString("tokenType"))
        assertEquals(8, s.getJSONObject(0).getJSONObject("otp").getInt("digits"))
    }

    @Test fun andotpShapeAndNoStarTag() {
        val a = JSONArray(String(PlainFormats.build("andotp", list)!!))
        assertEquals(2, a.length())
        assertEquals("TOTP", a.getJSONObject(0).getString("type"))
        assertEquals(listOf("Work"), (0 until a.getJSONObject(0).getJSONArray("tags").length()).map { a.getJSONObject(0).getJSONArray("tags").getString(it) })
    }

    @Test fun copyIsIndependentOfWipe() {
        val c = list[0].copyOf()
        list[0].secret.fill(0)
        assertTrue(c.secret.any { it != 0.toByte() })
        System.arraycopy(key, 0, list[0].secret, 0, key.size)
    }

    @Test fun unknownFormatOrEmptyIsNull() {
        assertNull(PlainFormats.build("x", list))
        assertNull(PlainFormats.build("aegis", emptyList()))
    }

    @Test fun aegisFieldsMatchSpec() {
        val j = JSONObject(String(PlainFormats.build("aegis", list)!!))
        assertEquals(1, j.getInt("version"))
        assertTrue(j.getJSONObject("header").isNull("slots"))
        assertTrue(j.getJSONObject("header").isNull("params"))
        assertEquals(3, j.getJSONObject("db").getInt("version"))
        val e = j.getJSONObject("db").getJSONArray("entries")
        val t = e.getJSONObject(0)
        assertEquals("SHA1", t.getJSONObject("info").getString("algo"))
        assertEquals(60, t.getJSONObject("info").getInt("period"))
        assertTrue(t.isNull("icon"))
        val st = e.getJSONObject(2)
        assertEquals("steam", st.getString("type"))
        assertEquals(5, st.getJSONObject("info").getInt("digits"))
        assertEquals(30, st.getJSONObject("info").getInt("period"))
        assertTrue(!st.getJSONObject("info").getString("secret").contains("="))
    }

    @Test fun twofasEveryKeyOfTheAppModelIsPresent() {
        val j = JSONObject(String(PlainFormats.build("2fas", list, 1700000000000L)!!))
        assertEquals(4, j.getInt("schemaVersion"))
        assertEquals(1700000000000L, j.getLong("updatedAt"))
        val s = j.getJSONArray("services").getJSONObject(1)
        for (k in listOf("name", "secret", "updatedAt", "serviceTypeID", "otp", "order", "badge", "icon", "groupId")) assertTrue(k, s.has(k))
        val o = s.getJSONObject("otp")
        for (k in listOf("link", "label", "account", "issuer", "digits", "period", "algorithm", "counter", "tokenType", "source")) assertTrue(k, o.has(k))
        assertEquals("HOTP", o.getString("tokenType"))
        assertEquals(7, o.getInt("counter"))
        assertEquals("TOTP", j.getJSONArray("services").getJSONObject(0).getJSONObject("otp").getString("tokenType"))
    }

    @Test fun andotpEntryFieldsMatchSource() {
        val a = JSONArray(String(PlainFormats.build("andotp", list)!!))
        val h = a.getJSONObject(1)
        assertEquals("HOTP", h.getString("type"))
        assertEquals(7L, h.getLong("counter"))
        assertTrue(!h.has("period"))
        assertEquals(2, a.length())
        assertEquals("Default", a.getJSONObject(0).getString("thumbnail"))
    }
}
