package com.ryovx.auth

import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

enum class Algo(val mac: String) { SHA1("HmacSHA1"), SHA256("HmacSHA256"), SHA512("HmacSHA512") }

/** RFC 6238 TOTP on top of RFC 4226 HOTP, using the platform's javax.crypto only. */
object Totp {
    fun code(secret: ByteArray, algo: Algo, digits: Int, period: Int, timeMillis: Long): String {
        val counter = Math.floorDiv(timeMillis / 1000L, period.toLong())
        val msg = ByteArray(8)
        var c = counter
        for (i in 7 downTo 0) { msg[i] = (c and 0xFF).toByte(); c = c shr 8 }
        val mac = Mac.getInstance(algo.mac)
        mac.init(SecretKeySpec(secret, algo.mac))
        val h = mac.doFinal(msg)
        val o = h[h.size - 1].toInt() and 0x0F
        val bin = ((h[o].toInt() and 0x7F) shl 24) or
            ((h[o + 1].toInt() and 0xFF) shl 16) or
            ((h[o + 2].toInt() and 0xFF) shl 8) or
            (h[o + 3].toInt() and 0xFF)
        var pow = 1L
        repeat(digits) { pow *= 10 }
        return (bin.toLong() % pow).toString().padStart(digits, '0')
    }

    /** Seconds left in the current period (1..period). */
    fun secondsLeft(period: Int, timeMillis: Long): Int =
        period - ((timeMillis / 1000L) % period).toInt()

    /** Fraction of the period remaining, 0..1. */
    fun fractionLeft(period: Int, timeMillis: Long): Float {
        val ms = timeMillis % (period * 1000L)
        return 1f - ms.toFloat() / (period * 1000f)
    }
}
