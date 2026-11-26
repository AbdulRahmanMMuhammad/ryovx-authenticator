package com.ryovx.auth

import org.json.JSONArray
import org.json.JSONObject

object PlainFormats {
    val formats = mapOf("aegis" to "ryovx-aegis-plain.json", "2fas" to "ryovx-2fas-plain.json", "andotp" to "ryovx-andotp-plain.json")

    fun usable(format: String, list: List<Account>) = list.filter { it.type == "totp" || it.type == "hotp" || (it.type == "steam" && format == "aegis") }

    fun build(format: String, list: List<Account>, nowMs: Long = System.currentTimeMillis()): ByteArray? {
        val l = usable(format, list)
        if (l.isEmpty()) return null
        val root: Any = when (format) {
            "aegis" -> aegis(l)
            "2fas" -> twofas(l, nowMs)
            "andotp" -> andotp(l)
            else -> return null
        }
        return root.toString().toByteArray(Charsets.UTF_8)
    }

    private fun secret(a: Account) = Base32.encode(a.secret).trimEnd('=')

    private fun aegis(l: List<Account>): JSONObject {
        val entries = JSONArray()
        for (a in l) entries.put(JSONObject().apply {
            put("type", a.type); put("uuid", a.id); put("name", a.name); put("issuer", a.issuer)
            put("note", a.note); put("favorite", a.tags.contains("★"))
            put("icon", JSONObject.NULL); put("icon_mime", JSONObject.NULL); put("icon_hash", JSONObject.NULL)
            put("info", JSONObject().apply {
                put("secret", secret(a))
                if (a.type == "steam") {
                    put("algo", "SHA1"); put("digits", 5); put("period", 30)
                } else {
                    put("algo", a.algo.name); put("digits", a.digits)
                    if (a.type == "hotp") put("counter", a.counter) else put("period", a.period)
                }
            })
            put("groups", JSONArray())
        })
        return JSONObject().put("version", 1)
            .put("header", JSONObject().put("slots", JSONObject.NULL).put("params", JSONObject.NULL))
            .put("db", JSONObject().put("version", 3).put("entries", entries).put("groups", JSONArray()))
    }

    private fun twofas(l: List<Account>, nowMs: Long): JSONObject {
        val services = JSONArray()
        l.forEachIndexed { i, a ->
            val steam = a.type == "steam"
            val label = if (a.issuer.isBlank()) a.name else if (a.name.isBlank()) a.issuer else a.issuer + ":" + a.name
            services.put(JSONObject().apply {
                put("name", a.issuer.ifBlank { a.name }); put("secret", secret(a))
                put("updatedAt", nowMs)
                put("serviceTypeID", JSONObject.NULL)
                put("otp", JSONObject().apply {
                    put("link", JSONObject.NULL); put("label", label)
                    put("account", a.name); put("issuer", a.issuer)
                    put("digits", if (steam) 5 else a.digits)
                    put("period", if (steam) 30 else a.period)
                    put("algorithm", if (steam) "SHA1" else a.algo.name)
                    put("counter", if (a.type == "hotp") a.counter else 0)
                    put("tokenType", a.type.uppercase())
                    put("source", "Manual")
                })
                put("order", JSONObject().put("position", i))
                put("badge", JSONObject.NULL)
                put("icon", JSONObject.NULL)
                put("groupId", JSONObject.NULL)
            })
        }
        return JSONObject().put("services", services).put("groups", JSONArray()).put("updatedAt", nowMs)
            .put("schemaVersion", 4).put("appVersionCode", 0).put("appVersionName", "").put("appOrigin", "android")
    }

    private fun andotp(l: List<Account>): JSONArray {
        val arr = JSONArray()
        for (a in l) arr.put(JSONObject().apply {
            val steam = a.type == "steam"
            put("secret", secret(a)); put("issuer", a.issuer); put("label", a.name)
            put("digits", if (steam) 5 else a.digits); put("type", a.type.uppercase())
            put("algorithm", if (steam) "SHA1" else a.algo.name)
            put("thumbnail", "Default"); put("last_used", 0); put("used_frequency", 0)
            put("tags", JSONArray(a.tags.filter { it != "★" }))
            if (a.type == "hotp") put("counter", a.counter) else put("period", if (steam) 30 else a.period)
        })
        return arr
    }
}
