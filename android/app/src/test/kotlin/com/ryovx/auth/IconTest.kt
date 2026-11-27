package com.ryovx.auth

import java.net.InetAddress
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class IconTest {
    private fun pub(s: String) = IconFetch.publicAddress(InetAddress.getByName(s))

    @Test fun privateAndLocalAddressesAreRejected() {
        for (a in listOf("127.0.0.1", "10.1.2.3", "172.16.0.1", "192.168.1.1", "169.254.169.254", "100.64.0.1", "0.0.0.0", "224.0.0.1", "198.18.0.1", "::1", "fe80::1", "fc00::1", "fd12::1", "::ffff:10.0.0.1", "::ffff:127.0.0.1", "64:ff9b::7f00:1", "2001:db8::1", "::")) {
            assertFalse(a, pub(a))
        }
    }

    @Test fun publicAddressesAreAccepted() {
        for (a in listOf("93.184.216.34", "8.8.8.8", "2606:4700:4700::1111")) assertTrue(a, pub(a))
    }

    @Test fun domainValidation() {
        assertEquals("example.com", IconFetch.normalizeDomain(" HTTPS://Example.com/x "))
        for (b in listOf("localhost", "10.0.0.1", "a.local", "nodot", "bad_host.com", "user@example.com", "example.com:8080", "[::1]", "1.2.3.4", "x.internal")) assertNull(b, IconFetch.normalizeDomain(b))
    }

    @Test fun redirectTargetsStaySameSiteAndHttps() {
        assertEquals(Pair("example.com", "/a.png"), IconFetch.resolve("example.com", "/", "https://example.com/a.png"))
        assertNull(IconFetch.resolve("example.com", "/", "http://example.com/a.png"))
        assertNull(IconFetch.resolve("example.com", "/", "https://user@example.com/a.png"))
        assertNull(IconFetch.resolve("example.com", "/", "https://example.com:444/a.png"))
        assertNull(IconFetch.resolve("example.com", "/", "//evil.test/a.png"))
        assertNull(IconFetch.resolve("example.com", "/", "javascript:alert(1)"))
        assertEquals(Pair("example.com", "/img/i.png"), IconFetch.resolve("example.com", "/img/page.html", "i.png"))
        assertTrue(IconFetch.sameSite("www.example.com", "example.com"))
        assertFalse(IconFetch.sameSite("evil.com", "example.com"))
    }

    @Test fun sameSiteUsesRegistrableDomain() {
        assertTrue(IconFetch.sameSite("static.example.com", "www.example.com"))
        assertTrue(IconFetch.sameSite("a.example.co.uk", "example.co.uk"))
        assertFalse(IconFetch.sameSite("example.co.uk", "other.co.uk"))
        assertFalse(IconFetch.sameSite("example.com.evil.test", "example.com"))
        assertFalse(IconFetch.sameSite("notexample.com", "example.com"))
    }

    @Test fun manifestLinkIsFoundOnSameSiteOnly() {
        assertEquals(Pair("example.com", "/m.json"), IconFetch.manifestLink("<link rel=\"manifest\" href=\"/m.json\">", "example.com", "/"))
        assertNull(IconFetch.manifestLink("<link rel=\"manifest\" href=\"https://evil.test/m.json\">", "example.com", "/"))
        assertNull(IconFetch.manifestLink("<link rel=\"icon\" href=\"/a.ico\">", "example.com", "/"))
    }

    @Test fun iconLinksPreferLargestSameSite() {
        val html = "<link rel=\"icon\" href=\"/a.ico\"><link rel=\"apple-touch-icon\" sizes=\"180x180\" href=\"/b.png\"><link rel=\"icon\" href=\"https://cdn.other.test/c.png\">"
        val l = IconFetch.iconLinks(html, "example.com", "/")
        assertEquals(listOf(Pair("example.com", "/b.png"), Pair("example.com", "/a.ico")), l)
    }

    @Test fun pbkdf2MatchesPlatform() {
        val salt = ByteArray(16) { it.toByte() }
        val pw = "correct horse battery".toCharArray()
        val spec = PBEKeySpec(pw, salt, 3000, 256)
        val ref = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        assertArrayEquals(ref, Pbkdf2.sha256(pw, salt, 3000, 32))
    }

    @Test fun base64MatchesJdk() {
        val rnd = java.util.Random(1)
        for (n in 0..40) {
            val b = ByteArray(n).also(rnd::nextBytes)
            val s = java.util.Base64.getEncoder().encodeToString(b)
            assertEquals(s, B64.encode(b))
            assertArrayEquals(b, B64.decode(s))
            assertArrayEquals(b, B64.decode(java.util.Base64.getMimeEncoder().encodeToString(b)))
        }
    }

    @Test fun pbkdf2NonAsciiAndLongPasswordsMatchPlatform() {
        val salt = ByteArray(32) { (it * 7).toByte() }
        val pws = listOf("كلمة سر طويلة جداً ١٢٣٤٥٦", "パスワードテスト１２３４", "密码测试密码测试", "пароль-проверка-123", "pw \uD83D\uDE00 emoji-pass", "x".repeat(130), "é".repeat(40))
        for (p in pws) {
            val spec = PBEKeySpec(p.toCharArray(), salt, 1200, 256)
            val ref = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            assertArrayEquals(p, ref, Pbkdf2.sha256(p.toCharArray(), salt, 1200, 32))
        }
    }

    @Test fun pbkdf2KnownAnswer() {
        val out = Pbkdf2.sha256("password".toCharArray(), "salt".toByteArray(), 1, 32)
        val hex = out.joinToString("") { "%02x".format(it) }
        assertEquals("120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b", hex)
    }

    @Test fun icoHeaderDetection() {
        val ico = ByteArray(40)
        ico[2] = 1
        ico[4] = 1
        assertEquals(true, IconFetch.isIco(ico))
        assertEquals(false, IconFetch.isIco(ByteArray(40)))
    }
}
