package com.ryovx.auth

import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

object Pbkdf2 {
    fun sha256(password: CharArray, salt: ByteArray, iterations: Int, bytes: Int): ByteArray {
        val pw = String(password).toByteArray(Charsets.UTF_8)
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(pw, "HmacSHA256"))
        val out = ByteArray(bytes)
        var block = 1
        var pos = 0
        while (pos < bytes) {
            mac.update(salt)
            mac.update(byteArrayOf((block ushr 24).toByte(), (block ushr 16).toByte(), (block ushr 8).toByte(), block.toByte()))
            var u = mac.doFinal()
            val t = u.copyOf()
            for (i in 1 until iterations) {
                u = mac.doFinal(u)
                for (j in t.indices) t[j] = (t[j].toInt() xor u[j].toInt()).toByte()
            }
            val n = minOf(t.size, bytes - pos)
            System.arraycopy(t, 0, out, pos, n)
            pos += n
            block++
        }
        pw.fill(0)
        return out
    }

    fun derive(password: CharArray, salt: ByteArray, iterations: Int): ByteArray {
        if (android.os.Build.VERSION.SDK_INT >= 26) {
            val spec = javax.crypto.spec.PBEKeySpec(password, salt, iterations, 256)
            try {
                return javax.crypto.SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            } finally { spec.clearPassword() }
        }
        return sha256(password, salt, iterations, 32)
    }
}

object B64 {
    private const val ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

    fun encode(b: ByteArray): String {
        val sb = StringBuilder()
        var i = 0
        while (i < b.size) {
            val x = (b[i].toInt() and 255) shl 16 or ((if (i + 1 < b.size) b[i + 1].toInt() and 255 else 0) shl 8) or (if (i + 2 < b.size) b[i + 2].toInt() and 255 else 0)
            sb.append(ALPHA[(x shr 18) and 63]).append(ALPHA[(x shr 12) and 63])
            sb.append(if (i + 1 < b.size) ALPHA[(x shr 6) and 63] else '=')
            sb.append(if (i + 2 < b.size) ALPHA[x and 63] else '=')
            i += 3
        }
        return sb.toString()
    }

    fun decode(s: String): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        var acc = 0
        var bits = 0
        for (c in s) {
            val v = when (c) {
                in 'A'..'Z' -> c - 'A'
                in 'a'..'z' -> c - 'a' + 26
                in '0'..'9' -> c - '0' + 52
                '+', '-' -> 62
                '/', '_' -> 63
                else -> continue
            }
            acc = (acc shl 6) or v
            bits += 6
            if (bits >= 8) {
                bits -= 8
                out.write((acc shr bits) and 255)
            }
        }
        return out.toByteArray()
    }
}

object LockPolicy {
    fun afterWipe(prev: String): String = if (prev == "none") "none" else "device"
    fun authFor(mode: String): Boolean = mode == "device"
    private val allowed = setOf(15L, 60L, 300L, 900L, 1800L, 3600L)
    fun delayMs(v: String?): Long = when {
        v == "never" -> -1L
        v != null && v.toLongOrNull() in allowed -> v.toLong() * 1000L
        else -> 0L
    }
    fun expired(delayMs: Long, elapsedMs: Long): Boolean = delayMs >= 0 && elapsedMs >= delayMs
}
