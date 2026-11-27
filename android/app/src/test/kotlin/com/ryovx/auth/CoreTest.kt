package com.ryovx.auth

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayOutputStream
import java.net.URLEncoder
import java.util.Base64

class CoreTest {
    private val sha1 = "12345678901234567890".toByteArray()
    private val sha256 = "12345678901234567890123456789012".toByteArray()
    private val sha512 = "1234567890123456789012345678901234567890123456789012345678901234".toByteArray()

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

    @Test fun rfc4226HotpVectors() {
        val want = listOf("755224", "287082", "359152", "969429", "338314", "254676", "287922", "162583", "399871", "520489")
        want.forEachIndexed { i, w -> assertEquals(w, Totp.hotp(sha1, Algo.SHA1, 6, i.toLong())) }
        val a = Account(issuer = "H", name = "x", secret = sha1, type = "hotp", counter = 3)
        assertEquals("969429", a.code(0))
        a.counter += 1
        assertEquals("338314", a.code(0))
        assertEquals(0, a.left(0))
    }

    @Test fun customPeriodAndDigits() {
        assertEquals(Totp.code(sha1, Algo.SHA1, 7, 60, 120_000), Totp.hotp(sha1, Algo.SHA1, 7, 2))
        assertEquals(7, Totp.code(sha1, Algo.SHA1, 7, 60, 59_000).length)
        assertEquals(10, Totp.code(sha1, Algo.SHA1, 10, 30, 59_000).length)
        assertEquals(1, Totp.secondsLeft(30, 29_999))
        assertEquals(30, Totp.secondsLeft(30, 30_000))
        assertEquals(60, Totp.secondsLeft(60, 60_000))
    }

    @Test fun steamFormat() {
        val alphabet = "23456789BCDFGHJKMNPQRTVWXY"
        val c = Totp.steam(sha1, 59_000)
        assertEquals(5, c.length)
        assertTrue(c.all { it in alphabet })
        assertEquals(c, Totp.steam(sha1, 59_000))
        assertEquals(c, Totp.steam(sha1, 31_000))
        val acc = Account(issuer = "Steam", name = "u", secret = sha1, digits = 5, type = "steam")
        assertEquals(c, acc.code(59_000))
        assertEquals(1, acc.left(59_000))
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

    @Test fun hotpAndSteamUris() {
        val h = OtpUri.parse("otpauth://hotp/Svc:me?secret=JBSWY3DPEHPK3PXP&issuer=Svc&counter=7")!!
        assertEquals("hotp", h.type); assertEquals(7L, h.counter)
        val h2 = OtpUri.parse(h.toUri())!!
        assertEquals("hotp", h2.type); assertEquals(7L, h2.counter)
        val s = OtpUri.parse("otpauth://totp/Steam:me?secret=JBSWY3DPEHPK3PXP&issuer=Steam&digits=5")!!
        assertEquals("steam", s.type)
    }

    @Test fun uriRejects() {
        assertNull(OtpUri.parse("otpauth://totp/x"))
        assertNull(OtpUri.parse("otpauth://totp/x?secret=JBSWY3DPEHPK3PXP&digits=12"))
        assertNull(OtpUri.parse("otpauth://totp/x?secret=JBSWY3DPEHPK3PXP&algorithm=MD5"))
        assertNull(OtpUri.parse("https://example.com"))
        assertNull(OtpUri.parse("otpauth://totp/x?secret=!!!"))
    }

    @Test fun jsonRoundTrip() {
        val l = listOf(
            Account(issuer = "A", name = "b", secret = sha1, digits = 7, period = 45, algo = Algo.SHA512),
            Account(issuer = "H", name = "c", secret = sha256, type = "hotp", counter = 9),
        )
        val r = Codec.fromJson(Codec.toJson(l))
        assertEquals(2, r.size)
        assertTrue(l[0].sameKeyAs(r[0])); assertEquals(45, r[0].period); assertEquals(Algo.SHA512, r[0].algo)
        assertEquals("hotp", r[1].type); assertEquals(9L, r[1].counter)
    }

    @Test fun exportRoundTripAndTamper() {
        val data = Codec.toJson(listOf(Account(issuer = "A", name = "b", secret = sha1)))
        val pw = "correct horse battery".toCharArray()
        val enc = ExportCrypto.encrypt(data, pw)
        assertArrayEquals(data, ExportCrypto.decrypt(enc, pw))
        assertNull(ExportCrypto.decrypt(enc, "wrong password!!".toCharArray()))
        val bad = enc.copyOf(); bad[bad.size - 1] = (bad[bad.size - 1].toInt() xor 1).toByte()
        assertNull(ExportCrypto.decrypt(bad, pw))
    }

    private fun varint(o: ByteArrayOutputStream, v: Long) {
        var x = v
        while (x >= 0x80) { o.write(((x and 0x7F) or 0x80).toInt()); x = x shr 7 }
        o.write(x.toInt())
    }

    private fun field(o: ByteArrayOutputStream, n: Int, b: ByteArray) { varint(o, (n shl 3 or 2).toLong()); varint(o, b.size.toLong()); o.write(b) }
    private fun num(o: ByteArrayOutputStream, n: Int, v: Long) { varint(o, (n shl 3).toLong()); varint(o, v) }

    private fun entry(secret: ByteArray, name: String, issuer: String, alg: Int, dig: Int, typ: Int, ctr: Long = 0): ByteArray {
        val o = ByteArrayOutputStream()
        field(o, 1, secret); field(o, 2, name.toByteArray()); field(o, 3, issuer.toByteArray())
        num(o, 4, alg.toLong()); num(o, 5, dig.toLong()); num(o, 6, typ.toLong())
        if (ctr != 0L) num(o, 7, ctr)
        return o.toByteArray()
    }

    private fun link(vararg entries: ByteArray): String {
        val o = ByteArrayOutputStream()
        for (e in entries) field(o, 1, e)
        num(o, 2, 1); num(o, 3, 1); num(o, 4, 0)
        val b64 = Base64.getEncoder().encodeToString(o.toByteArray())
        return "otpauth-migration://offline?data=" + URLEncoder.encode(b64, "UTF-8")
    }

    @Test fun migrationParsesAllKinds() {
        val r = Migration.parse(link(
            entry(sha1, "alice@example.com", "Example", 1, 1, 2),
            entry(sha256, "Svc:bob", "", 2, 2, 2),
            entry(sha512, "carol", "Hot", 3, 1, 1, 5),
            entry(sha1, "md5user", "Old", 4, 1, 2),
        ))!!
        assertEquals(3, r.accounts.size)
        assertEquals(1, r.skipped)
        val a = r.accounts[0]
        assertEquals("Example", a.issuer); assertEquals("alice@example.com", a.name)
        assertEquals(Algo.SHA1, a.algo); assertEquals(6, a.digits); assertEquals("totp", a.type)
        assertArrayEquals(sha1, a.secret)
        val b = r.accounts[1]
        assertEquals("Svc", b.issuer); assertEquals("bob", b.name); assertEquals(Algo.SHA256, b.algo); assertEquals(8, b.digits)
        val c = r.accounts[2]
        assertEquals("hotp", c.type); assertEquals(5L, c.counter); assertEquals(Algo.SHA512, c.algo)
        assertEquals(Totp.hotp(sha512, Algo.SHA512, 6, 5), c.code(0))
    }

    @Test fun migrationRejectsBadInput() {
        assertNull(Migration.parse("https://example.com"))
        assertNull(Migration.parse("otpauth-migration://offline"))
        assertNull(Migration.parse("otpauth-migration://offline?data=%%%"))
        assertNull(Migration.parse("otpauth-migration://offline?data=" + URLEncoder.encode(Base64.getEncoder().encodeToString(byteArrayOf(0x0A, 0x7F, 1, 2)), "UTF-8")))
        val empty = Migration.parse(link())
        assertNotNull(empty)
        assertEquals(0, empty!!.accounts.size)
    }

    @Test fun migrationPlusAndPadding() {
        val raw = link(entry(sha1, "n", "i", 1, 1, 2)).replace("%2B", "+").replace("%2F", "/")
        assertEquals(1, Migration.parse(raw)!!.accounts.size)
    }

    @Test fun exportSnapshotSurvivesSecretZeroing() {
        val secret = sha1.copyOf()
        val list = listOf(Account(issuer = "A", name = "b", secret = secret))
        val plain = Codec.toJson(list)
        for (a in list) a.secret.fill(0)
        val pw = "correct horse battery".toCharArray()
        val back = Codec.fromJson(ExportCrypto.decrypt(ExportCrypto.encrypt(plain, pw), pw)!!)
        assertArrayEquals(sha1, back[0].secret)
    }

    @Test fun migrationEncodeRoundTrips() {
        val list = listOf(
            Account(issuer = "A", name = "x@y", secret = sha1, digits = 6),
            Account(issuer = "B", name = "z", secret = sha256, algo = Algo.SHA256, digits = 8),
            Account(issuer = "C", name = "h", secret = sha1, type = "hotp", counter = 7),
            Account(issuer = "Steam", name = "s", secret = sha1, digits = 5, type = "steam"),
            Account(issuer = "D", name = "p", secret = sha1, period = 60),
        )
        val e = Migration.encode(list)
        assertEquals(2, e.skipped)
        assertEquals(1, e.links.size)
        val back = Migration.parse(e.links[0])!!.accounts
        assertEquals(3, back.size)
        assertEquals("A", back[0].issuer)
        assertEquals(Algo.SHA256, back[1].algo)
        assertEquals(8, back[1].digits)
        assertEquals("hotp", back[2].type)
        assertEquals(7L, back[2].counter)
        assertArrayEquals(sha1, back[0].secret)
    }

    @Test fun migrationEncodeSplitsIntoBatches() {
        val list = (1..13).map { Account(issuer = "S$it", name = "n$it", secret = sha1) }
        val e = Migration.encode(list)
        assertEquals(3, e.links.size)
        assertEquals(13, e.links.sumOf { Migration.parse(it)!!.accounts.size })
    }

    @Test fun tagsSurviveJson() {
        val a = Account(issuer = "A", name = "n", secret = sha1, tags = listOf("work", "Mine"))
        val back = Codec.fromJson(Codec.toJson(listOf(a)))
        assertEquals(listOf("work", "Mine"), back[0].tags)
        val old = Codec.fromJson("""{"v":2,"accounts":[{"issuer":"A","name":"n","secret":"GEZDGNBVGY3TQOJQ"}]}""".toByteArray())
        assertEquals(emptyList<String>(), old[0].tags)
    }

    private val svcSample = """{"acme":{"n":"Acme","d":"Work inbox","l":"AAAA"}}"""

    @Test fun servicesRideInTheProtectedBackupAndRestore() {
        val acc = listOf(Account(issuer = "A", name = "b", secret = sha1))
        Codec.services = svcSample
        val pw = "correct horse battery".toCharArray()
        val enc = ExportCrypto.encrypt(Codec.toJson(acc), pw)
        Codec.services = ""
        val plain = ExportCrypto.decrypt(enc, pw)!!
        assertEquals(1, Codec.fromJson(plain).size)
        val sv = Codec.servicesOf(plain)
        assertEquals("Work inbox", org.json.JSONObject(sv).getJSONObject("acme").getString("d"))
        Codec.services = ""
    }

    @Test fun oldFormatBackupsHaveNoServicesAndStillLoad() {
        val old = """{"v":3,"accounts":[{"issuer":"A","name":"n","secret":"GEZDGNBVGY3TQOJQ"}]}""".toByteArray()
        assertEquals(1, Codec.fromJson(old).size)
        assertEquals("", Codec.servicesOf(old))
    }

    @Test fun readersThatOnlyKnowAccountsIgnoreTheServicesSection() {
        Codec.services = svcSample
        val bytes = Codec.toJson(listOf(Account(issuer = "A", name = "b", secret = sha1)))
        Codec.services = ""
        val root = org.json.JSONObject(String(bytes))
        assertEquals(3, root.getInt("v"))
        assertEquals(1, root.getJSONArray("accounts").length())
        assertEquals("A", root.getJSONArray("accounts").getJSONObject(0).getString("issuer"))
        assertTrue(root.has("services"))
    }

    @Test fun restoreKeepsExistingServicesAndAddsMissingOnes() {
        val cur = """{"acme":{"n":"Acme","d":"mine","l":""}}"""
        val inc = """{"acme":{"n":"Acme","d":"theirs","l":""},"zed":{"n":"Zed","d":"","l":""}}"""
        val m = org.json.JSONObject(Codec.mergeServices(cur, inc))
        assertEquals("mine", m.getJSONObject("acme").getString("d"))
        assertTrue(m.has("zed"))
    }

    @Test fun steamUriSurvivesRename() {
        val a = Account(issuer = "Steam", name = "me", secret = sha1, digits = 5, type = "steam")
        a.issuer = "Gaming"
        val back = OtpUri.parse(a.toUri())!!
        assertEquals("steam", back.type)
        assertEquals(a.code(59_000), back.code(59_000))
    }

    @Test fun base32RejectsMistypedKeys() {
        assertNull(Base32.decode("AAA"))
        assertNull(Base32.decode("AAAAB"))
        assertNotNull(Base32.decode("AAAA"))
        assertEquals("foobar", String(Base32.decode("MZXW6YTBOI")!!))
    }

    @Test fun migrationSkipsEntryWithUnsupportedWireType() {
        val bad = ByteArrayOutputStream().apply { varint(this, (1 shl 3) or 3) }.toByteArray()
        val r = Migration.parse(link(bad, entry(sha1, "n", "i", 1, 1, 2)))!!
        assertEquals(1, r.accounts.size)
        assertEquals(1, r.skipped)
    }

    @Test fun lenientReadKeepsGoodEntriesWhenOneIsCorrupt() {
        val json = ("""{"v":3,"accounts":[{"issuer":"A","name":"n","secret":"GEZDGNBVGY3TQOJQ"},""" +
            """{"issuer":"B","name":"n","secret":"!!"}]}""").toByteArray()
        var threw = false
        try { Codec.fromJson(json) } catch (e: Exception) { threw = true }
        assertTrue(threw)
        val lenient = Codec.fromJsonLenient(json)
        assertEquals(1, lenient.size)
        assertEquals("A", lenient[0].issuer)
    }

    @Test fun malformedOrOversizedServicesAreDropped() {
        assertEquals("", Codec.servicesOf("""{"accounts":[],"services":{"a":{"n":""},"b":5}}""".toByteArray()))
        assertEquals("", Codec.servicesOf("not json".toByteArray()))
        assertEquals(0, Codec.cleanServices("""{"a":{"n":"A","d":"","l":"${"x".repeat(170000)}"}}""").getJSONObject("a").getString("l").length)
    }
}
