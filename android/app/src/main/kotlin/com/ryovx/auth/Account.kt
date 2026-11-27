package com.ryovx.auth

import org.json.JSONArray
import org.json.JSONObject
import java.net.URLDecoder
import java.net.URLEncoder
import java.util.UUID

class Account(
    val id: String = UUID.randomUUID().toString(),
    var issuer: String,
    var name: String,
    val secret: ByteArray,
    val algo: Algo = Algo.SHA1,
    val digits: Int = 6,
    val period: Int = 30,
    val type: String = "totp",
    var counter: Long = 0,
    var tags: List<String> = emptyList(),
    var note: String = "",
) {
    fun copyOf() = Account(id, issuer, name, secret.copyOf(), algo, digits, period, type, counter, tags, note)

    fun sameKeyAs(o: Account) = issuer == o.issuer && name == o.name && secret.contentEquals(o.secret)

    fun code(now: Long): String = when (type) {
        "hotp" -> Totp.hotp(secret, algo, digits, counter)
        "steam" -> Totp.steam(secret, now)
        else -> Totp.code(secret, algo, digits, period, now)
    }

    fun left(now: Long): Int = if (type == "hotp") 0 else Totp.secondsLeft(if (type == "steam") 30 else period, now)

    fun toUri(): String {
        fun enc(s: String) = URLEncoder.encode(s, "UTF-8").replace("+", "%20")
        val label = if (issuer.isBlank()) enc(name) else enc(issuer) + ":" + enc(name)
        val kind = if (type == "hotp") "hotp" else "totp"
        val sb = StringBuilder("otpauth://").append(kind).append("/").append(label)
            .append("?secret=").append(Base32.encode(secret))
        if (issuer.isNotBlank()) sb.append("&issuer=").append(enc(issuer))
        sb.append("&algorithm=").append(algo.name).append("&digits=").append(digits)
        if (type == "hotp") sb.append("&counter=").append(counter) else sb.append("&period=").append(period)
        if (type == "steam") sb.append("&ryovxtype=steam")
        return sb.toString()
    }
}

object Codec {
    @Volatile var services: String = ""

    fun cleanServices(raw: String): JSONObject {
        val out = JSONObject()
        val src = try { JSONObject(raw.ifBlank { "{}" }) } catch (e: Exception) { return out }
        val keys = src.keys()
        var n = 0
        while (keys.hasNext() && n < 200) {
            val k = keys.next()
            val v = src.optJSONObject(k) ?: continue
            val name = v.optString("n")
            if (name.isBlank() || name.length > 100) continue
            val logo = v.optString("l")
            out.put(k.take(100), JSONObject().put("n", name).put("d", v.optString("d").take(300)).put("l", if (logo.length > 160_000) "" else logo).put("w", v.optString("w").take(253).let { if (it.isEmpty() || IconFetch.normalizeDomain(it) == it) it else "" }).put("t", v.optString("t").take(13).let { t -> if (t.all { c -> c.isDigit() }) t else "" }))
            n++
        }
        return out
    }

    fun servicesOf(bytes: ByteArray): String = try {
        val o = JSONObject(String(bytes, Charsets.UTF_8)).optJSONObject("services")
        if (o == null) "" else cleanServices(o.toString()).let { if (it.length() == 0) "" else it.toString() }
    } catch (e: Exception) { "" }

    fun mergeServices(current: String, incoming: String): String {
        val a = cleanServices(current)
        val b = cleanServices(incoming)
        val keys = b.keys()
        while (keys.hasNext()) { val k = keys.next(); if (!a.has(k)) a.put(k, b.get(k)) }
        return if (a.length() == 0) "" else a.toString()
    }

    fun toJson(list: List<Account>): ByteArray {
        val arr = JSONArray()
        for (a in list) arr.put(JSONObject().apply {
            put("id", a.id); put("issuer", a.issuer); put("name", a.name)
            put("secret", Base32.encode(a.secret)); put("algo", a.algo.name)
            put("digits", a.digits); put("period", a.period)
            put("type", a.type); put("counter", a.counter)
            put("tags", JSONArray(a.tags))
            if (a.note.isNotBlank()) put("note", a.note)
        })
        val root = JSONObject().put("v", 3).put("accounts", arr)
        val sv = cleanServices(services)
        if (sv.length() > 0) root.put("services", sv)
        return root.toString().toByteArray(Charsets.UTF_8)
    }

    fun fromJson(bytes: ByteArray): List<Account> = entries(bytes, false)

    /**
     * Vault recovery reader. A single damaged entry must not make the whole vault unreadable,
     * so entries that no longer parse are dropped and the rest are kept.
     */
    fun fromJsonLenient(bytes: ByteArray): List<Account> = entries(bytes, true)

    private fun entries(bytes: ByteArray, lenient: Boolean): List<Account> {
        val root = JSONObject(String(bytes, Charsets.UTF_8))
        val arr = root.getJSONArray("accounts")
        val out = ArrayList<Account>(arr.length())
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            val a = if (lenient) runCatching { entry(o) }.getOrNull() else entry(o)
            if (a != null) out.add(a)
        }
        return out
    }

    private fun entry(o: JSONObject): Account {
        val secret = Base32.decode(o.getString("secret")) ?: throw IllegalArgumentException("secret")
        val digits = o.optInt("digits", 6)
        val period = o.optInt("period", 30)
        val type = o.optString("type", "totp")
        require(digits in 5..10 && period in 5..300 && type in setOf("totp", "hotp", "steam"))
        return Account(
            id = o.optString("id").ifBlank { UUID.randomUUID().toString() },
            issuer = o.optString("issuer"), name = o.optString("name"), secret = secret,
            algo = runCatching { Algo.valueOf(o.optString("algo", "SHA1")) }.getOrDefault(Algo.SHA1),
            digits = digits, period = period, type = type, counter = o.optLong("counter", 0),
            tags = o.optJSONArray("tags")?.let { t -> (0 until t.length()).map { t.getString(it) }.filter { it.isNotBlank() }.distinct() } ?: emptyList(),
            note = o.optString("note").trim().take(500),
        )
    }
}

object OtpUri {
    fun parse(raw: String): Account? {
        val s = raw.trim()
        val kind = when {
            s.startsWith("otpauth://totp/", ignoreCase = true) -> "totp"
            s.startsWith("otpauth://hotp/", ignoreCase = true) -> "hotp"
            else -> return null
        }
        val rest = s.substring("otpauth://totp/".length)
        val q = rest.indexOf('?')
        val labelRaw = if (q >= 0) rest.substring(0, q) else rest
        val query = if (q >= 0) rest.substring(q + 1) else ""
        fun dec(x: String) = try { URLDecoder.decode(x.replace("+", "%2B"), "UTF-8") } catch (e: Exception) { x }
        val params = HashMap<String, String>()
        for (kv in query.split('&')) {
            if (kv.isEmpty()) continue
            val i = kv.indexOf('=')
            if (i > 0) params[kv.substring(0, i).lowercase()] = dec(kv.substring(i + 1))
        }
        val secret = Base32.decode(params["secret"] ?: return null) ?: return null
        val label = dec(labelRaw)
        var issuer = params["issuer"] ?: ""
        var name = label
        val c = label.indexOf(':')
        if (c >= 0) {
            if (issuer.isBlank()) issuer = label.substring(0, c).trim()
            name = label.substring(c + 1).trim()
        }
        val digits = params["digits"]?.toIntOrNull() ?: 6
        val period = params["period"]?.toIntOrNull() ?: 30
        if (digits !in 5..10 || period !in 5..300) return null
        val algo = when ((params["algorithm"] ?: "SHA1").uppercase()) {
            "SHA1" -> Algo.SHA1; "SHA256" -> Algo.SHA256; "SHA512" -> Algo.SHA512; else -> return null
        }
        if (issuer.isBlank() && name.isBlank()) return null
        val type = if (kind == "totp" && digits == 5 && (params["ryovxtype"] == "steam" || issuer.equals("Steam", true))) "steam" else kind
        return Account(issuer = issuer.take(80), name = name.take(120), secret = secret, algo = algo, digits = digits, period = period,
            type = type, counter = params["counter"]?.toLongOrNull() ?: 0)
    }
}

object Migration {
    class Encoded(val links: List<String>, val skipped: Int)

    private fun varint(o: java.io.ByteArrayOutputStream, v0: Long) {
        var v = v0
        while (v and 0x7FL.inv() != 0L) { o.write(((v and 0x7F) or 0x80).toInt()); v = v ushr 7 }
        o.write(v.toInt())
    }

    private fun field(o: java.io.ByteArrayOutputStream, n: Int, b: ByteArray) {
        varint(o, ((n shl 3) or 2).toLong()); varint(o, b.size.toLong()); o.write(b)
    }

    private fun num(o: java.io.ByteArrayOutputStream, n: Int, v: Long) {
        varint(o, (n shl 3).toLong()); varint(o, v)
    }

    fun encode(list: List<Account>, perCode: Int = 6): Encoded {
        val ok = list.filter { it.type != "steam" && it.digits in setOf(6, 8) && (it.type == "hotp" || it.period == 30) }
        val chunks = ok.chunked(perCode)
        val batch = (System.nanoTime() and 0x7FFFFFFF).toInt()
        val links = chunks.mapIndexed { i, part ->
            val p = java.io.ByteArrayOutputStream()
            for (a in part) {
                val e = java.io.ByteArrayOutputStream()
                field(e, 1, a.secret)
                field(e, 2, a.name.toByteArray(Charsets.UTF_8))
                field(e, 3, a.issuer.toByteArray(Charsets.UTF_8))
                num(e, 4, when (a.algo) { Algo.SHA1 -> 1L; Algo.SHA256 -> 2L; Algo.SHA512 -> 3L })
                num(e, 5, if (a.digits == 8) 2L else 1L)
                num(e, 6, if (a.type == "hotp") 1L else 2L)
                if (a.type == "hotp") num(e, 7, a.counter)
                field(p, 1, e.toByteArray())
            }
            num(p, 2, 1); num(p, 3, chunks.size.toLong()); num(p, 4, i.toLong()); num(p, 5, batch.toLong())
            "otpauth-migration://offline?data=" + URLEncoder.encode(B64.encode(p.toByteArray()), "UTF-8")
        }
        return Encoded(links, list.size - ok.size)
    }

    class Result(val accounts: List<Account>, val skipped: Int)

    private class Reader(val b: ByteArray) {
        var p = 0
        fun more() = p < b.size
        fun varint(): Long {
            var r = 0L; var s = 0
            while (true) {
                if (p >= b.size || s > 63) throw IllegalArgumentException("varint")
                val x = b[p++].toInt()
                r = r or ((x and 0x7F).toLong() shl s)
                if (x and 0x80 == 0) return r
                s += 7
            }
        }
        fun bytes(): ByteArray {
            val n = varint().toInt()
            if (n < 0 || p + n > b.size) throw IllegalArgumentException("len")
            val r = b.copyOfRange(p, p + n); p += n; return r
        }
        fun skip(wire: Int) {
            when (wire) { 0 -> varint(); 1 -> p += 8; 2 -> bytes(); 5 -> p += 4; else -> throw IllegalArgumentException("wire") }
        }
    }

    fun parse(link: String): Result? {
        val s = link.trim()
        if (!s.startsWith("otpauth-migration://", ignoreCase = true)) return null
        val q = s.indexOf("data=")
        if (q < 0) return null
        val raw = try {
            val data = URLDecoder.decode(s.substring(q + 5).substringBefore('&').replace("+", "%2B"), "UTF-8")
            B64.decode(data)
        } catch (e: Exception) { return null }
        val ok = ArrayList<Account>()
        var skipped = 0
        try {
            val r = Reader(raw)
            while (r.more()) {
                val tag = r.varint().toInt()
                if (tag shr 3 == 1 && tag and 7 == 2) {
                    val body = r.bytes()
                    val a = try { one(body) } catch (e: Exception) { null }
                    if (a == null) skipped++ else ok.add(a)
                } else r.skip(tag and 7)
            }
        } catch (e: Exception) { return null }
        return Result(ok, skipped)
    }

    private fun one(b: ByteArray): Account? {
        val r = Reader(b)
        var secret = ByteArray(0); var name = ""; var issuer = ""
        var alg = 1; var dig = 1; var typ = 2; var ctr = 0L
        while (r.more()) {
            val tag = r.varint().toInt()
            when (tag) {
                10 -> secret = r.bytes()
                18 -> name = String(r.bytes(), Charsets.UTF_8)
                26 -> issuer = String(r.bytes(), Charsets.UTF_8)
                32 -> alg = r.varint().toInt()
                40 -> dig = r.varint().toInt()
                48 -> typ = r.varint().toInt()
                56 -> ctr = r.varint()
                else -> r.skip(tag and 7)
            }
        }
        if (secret.isEmpty()) return null
        val algo = when (alg) { 0, 1 -> Algo.SHA1; 2 -> Algo.SHA256; 3 -> Algo.SHA512; else -> return null }
        val digits = when (dig) { 0, 1 -> 6; 2 -> 8; else -> return null }
        val type = when (typ) { 1 -> "hotp"; 2, 0 -> "totp"; else -> return null }
        var iss = issuer; var nm = name
        val c = nm.indexOf(':')
        if (c >= 0) { if (iss.isBlank()) iss = nm.substring(0, c).trim(); nm = nm.substring(c + 1).trim() }
        return Account(issuer = iss.take(80), name = nm.take(120), secret = secret, algo = algo, digits = digits, type = type, counter = ctr)
    }
}
