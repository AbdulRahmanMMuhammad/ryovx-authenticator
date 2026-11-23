package com.ryovx.auth

import org.junit.Assert.*
import org.junit.Test

class CoreTest {
    private val sha1 = "12345678901234567890".toByteArray()
    private val sha256 = "12345678901234567890123456789012".toByteArray()
    private val sha512 = "1234567890123456789012345678901234567890123456789012345678901234".toByteArray()

    // RFC 6238 Appendix B vectors (8 digits)
    @Test fun rfc6238Sha1() {
        assertEquals("94287082", Totp.code(sha1, Algo.SHA1, 8, 30, 59_000))
        assertEquals("07081804", Totp.code(sha1, Algo.SHA1, 8, 30, 1111111109_000))
        assertEquals("14050471", Totp.code(sha1, Algo.SHA1, 8, 30, 1111111111_000))
        assertEquals("89005924", Totp.code(sha1, Algo.SHA1, 8, 30, 1234567890_000))
        assertEquals("69279037", Totp.code(sha1, Algo.SHA1, 8, 30, 2000000000_000))
        assertEquals("65353130", Totp.code(sha1, Algo.SHA1, 8, 30, 20000000000_000))
    }
    @Test fun rfc6238Sha256() {
        assertEquals("46119246", Totp.code(sha256, Algo.SHA256, 8, 30, 59_000))
        assertEquals("68084774", Totp.code(sha256, Algo.SHA256, 8, 30, 1111111109_000))
        assertEquals("77737706", Totp.code(sha256, Algo.SHA256, 8, 30, 20000000000_000))
    }
    @Test fun rfc6238Sha512() {
        assertEquals("90693936", Totp.code(sha512, Algo.SHA512, 8, 30, 59_000))
        assertEquals("25091201", Totp.code(sha512, Algo.SHA512, 8, 30, 1111111109_000))
        assertEquals("47863826", Totp.code(sha512, Algo.SHA512, 8, 30, 20000000000_000))
    }
    @Test fun sixDigitsIsTruncationOfSameValue() {
        assertEquals("287082", Totp.code(sha1, Algo.SHA1, 6, 30, 59_000))
    }
    @Test fun timing() {
        assertEquals(1, Totp.secondsLeft(30, 29_999))
        assertEquals(30, Totp.secondsLeft(30, 30_000))
        assertEquals(0.5f, Totp.fractionLeft(30, 15_000), 0.001f)
    }
    @Test fun base32() {
        assertEquals("MZXW6YTBOI", Base32.encode("foobar".toByteArray()))
        assertArrayEquals("foobar".toByteArray(), Base32.decode("mzxw 6ytb-oi=="))
        assertNull(Base32.decode("1!"))
        assertNull(Base32.decode(""))
        assertEquals("GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", Base32.encode(sha1))
    }
    @Test fun uriRoundTrip() {
        val a = OtpUri.parse("otpauth://totp/Example%3Aalice%40example.com?secret=JBSWY3DPEHPK3PXP&issuer=Example&digits=8&period=60&algorithm=SHA256")!!
        assertEquals("Example", a.issuer); assertEquals("alice@example.com", a.name)
        assertEquals(8, a.digits); assertEquals(60, a.period); assertEquals(Algo.SHA256, a.algo)
        val b = OtpUri.parse(a.toUri())!!
        assertTrue(a.sameKeyAs(b)); assertEquals(a.digits, b.digits); assertEquals(a.algo, b.algo)
    }
    @Test fun uriRejects() {
        assertNull(OtpUri.parse("otpauth://hotp/x?secret=JBSWY3DPEHPK3PXP"))
        assertNull(OtpUri.parse("otpauth://totp/x"))
        assertNull(OtpUri.parse("otpauth://totp/x?secret=JBSWY3DPEHPK3PXP&digits=12"))
        assertNull(OtpUri.parse("https://example.com"))
    }
    @Test fun jsonRoundTrip() {
        val l = listOf(Account(issuer = "A", name = "b", secret = sha1, digits = 7, period = 45, algo = Algo.SHA512))
        val r = Codec.fromJson(Codec.toJson(l))
        assertTrue(l[0].sameKeyAs(r[0])); assertEquals(7, r[0].digits); assertEquals(45, r[0].period); assertEquals(Algo.SHA512, r[0].algo)
    }
    @Test fun exportRoundTripAndTamper() {
        val plain = Codec.toJson(listOf(Account(issuer = "A", name = "b", secret = sha1)))
        val pw = "correct horse battery".toCharArray()
        val f = ExportCrypto.encrypt(plain, pw, 100_000)
        assertArrayEquals(plain, ExportCrypto.decrypt(f, pw))
        assertNull(ExportCrypto.decrypt(f, "wrong password!!".toCharArray()))
        val t = f.copyOf(); t[t.size - 1] = (t[t.size - 1].toInt() xor 1).toByte()
        assertNull(ExportCrypto.decrypt(t, pw))
        val h = f.copyOf(); h[9] = (h[9].toInt() xor 1).toByte()
        assertNull(ExportCrypto.decrypt(h, pw))
        assertNull(ExportCrypto.decrypt(ByteArray(10), pw))
        assertFalse(f.contentEquals(ExportCrypto.encrypt(plain, pw, 100_000)))
    }
}
