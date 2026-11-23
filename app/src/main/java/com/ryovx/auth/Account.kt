package com.ryovx.auth

import org.json.JSONArray
import org.json.JSONObject
import java.net.URLDecoder
import java.net.URLEncoder
import java.util.UUID

class Account(
    val id: String = UUID.randomUUID().toString(),
    val issuer: String,
    val name: String,
    val secret: ByteArray,
    val algo: Algo = Algo.SHA1,
    val digits: Int = 6,
    val period: Int = 30,
) {
    val title: String get() = issuer.ifBlank { name }
    val subtitle: String get() = if (issuer.isBlank()) "" else name
    fun sameKeyAs(o: Account) = issuer == o.issuer && name == o.name && secret.contentEquals(o.secret)

    fun toUri(): String {
        fun enc(s: String) = URLEncoder.encode(s, "UTF-8").replace("+", "%20")
        val label = if (issuer.isBlank()) enc(name) else enc(issuer) + ":" + enc(name)
        val sb = StringBuilder("otpauth://totp/").append(label)
            .append("?secret=").append(Base32.encode(secret))
        if (issuer.isNotBlank()) sb.append("&issuer=").append(enc(issuer))
        sb.append("&algorithm=").append(algo.name).append("&digits=").append(digits).append("&period=").append(period)
        return sb.toString()
    }
}

object Codec {
    fun toJson(list: List<Account>): ByteArray {
        val arr = JSONArray()
        for (a in list) arr.put(JSONObject().apply {
            put("id", a.id); put("issuer", a.issuer); put("name", a.name)
            put("secret", Base32.encode(a.secret)); put("algo", a.algo.name)
            put("digits", a.digits); put("period", a.period)
        })
        return JSONObject().put("v", 1).put("accounts", arr).toString().toByteArray(Charsets.UTF_8)
    }

    fun fromJson(bytes: ByteArray): List<Account> {
        val root = JSONObject(String(bytes, Charsets.UTF_8))
        val arr = root.getJSONArray("accounts")
        val out = ArrayList<Account>(arr.length())
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            val secret = Base32.decode(o.getString("secret")) ?: throw IllegalArgumentException("secret")
            val digits = o.optInt("digits", 6)
            val period = o.optInt("period", 30)
            require(digits in 6..8 && period in 10..120)
            out.add(Account(
                id = o.optString("id").ifBlank { UUID.randomUUID().toString() },
                issuer = o.optString("issuer"), name = o.optString("name"), secret = secret,
                algo = runCatching { Algo.valueOf(o.optString("algo", "SHA1")) }.getOrDefault(Algo.SHA1),
                digits = digits, period = period,
            ))
        }
        return out
    }
}

/** Parses otpauth://totp/Label?secret=...  Returns null when not a usable TOTP link. */
object OtpUri {
    fun parse(raw: String): Account? {
        val s = raw.trim()
        if (!s.startsWith("otpauth://totp/", ignoreCase = true)) return null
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
        if (digits !in 6..8 || period !in 10..120) return null
        val algo = when ((params["algorithm"] ?: "SHA1").uppercase()) {
            "SHA1" -> Algo.SHA1; "SHA256" -> Algo.SHA256; "SHA512" -> Algo.SHA512; else -> return null
        }
        if (issuer.isBlank() && name.isBlank()) return null
        return Account(issuer = issuer, name = name, secret = secret, algo = algo, digits = digits, period = period)
    }
}
