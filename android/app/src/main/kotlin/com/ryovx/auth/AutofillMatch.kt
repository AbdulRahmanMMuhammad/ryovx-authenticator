package com.ryovx.auth

object AutofillMatch {
    private val generic = setOf(
        "www", "com", "org", "net", "edu", "gov", "app", "apps", "android", "mobile", "login", "signin",
        "accounts", "account", "auth", "secure", "id", "web", "main", "client", "release", "debug", "beta",
        "browser", "chrome", "google", "ios", "co", "io", "dev", "the",
    )
    private val keepGoogle = setOf("google")
    private val otpWord = Regex("(otp|totp|2fa|mfa|two.?factor|two.?step|verification|verify|authenticator|security.?code|one.?time|passcode|auth.?code|sms.?code|login.?code)", RegexOption.IGNORE_CASE)
    private val passWord = Regex("pass.?w(or)?d|pwd|pin", RegexOption.IGNORE_CASE)

    fun norm(s: String) = s.lowercase().filter { it.isLetterOrDigit() }

    fun tokens(pkg: String?, domain: String?): Set<String> {
        val out = HashSet<String>()
        fun add(raw: String?, allowGoogle: Boolean) {
            if (raw.isNullOrBlank()) return
            for (p in raw.lowercase().split('.', '-', '_', '/', ':')) {
                val t = norm(p)
                if (t.length < 3) continue
                if (t in generic && !(allowGoogle && t in keepGoogle)) continue
                out.add(t)
            }
        }
        add(domain, true)
        val pk = pkg ?: ""
        add(if (pk.startsWith("com.google.android") || pk.startsWith("com.android")) pk.substringAfterLast('.') else pk, false)
        return out
    }

    fun matches(issuer: String, name: String, tokens: Set<String>): Boolean {
        val i = norm(issuer)
        if (i.length < 3) return false
        return tokens.any { t -> i == t || (t.length >= 4 && i.contains(t)) || (i.length >= 4 && t.contains(i)) }
    }

    fun order(list: List<Account>, tokens: Set<String>): Pair<List<Account>, List<Account>> {
        val ok = list.filter { it.type == "totp" }
        val m = ok.filter { matches(it.issuer, it.name, tokens) }
        return Pair(m, ok - m.toSet())
    }

    fun looksOtp(hints: List<String>, idEntry: String?, hint: String?, desc: String?, isPassword: Boolean): Boolean {
        if (isPassword) return false
        if (hints.any { it.equals("smsOTPCode", true) || it.contains("otp", true) || it.contains("2fa", true) }) return true
        val texts = listOfNotNull(idEntry, hint, desc)
        if (texts.any { passWord.containsMatchIn(it) && !otpWord.containsMatchIn(it) }) return false
        return texts.any { otpWord.containsMatchIn(it) }
    }
}
