package com.ryovx.auth

import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

enum class Algo(val mac: String) { SHA1("HmacSHA1"), SHA256("HmacSHA256"), SHA512("HmacSHA512") }

object Totp {
    private const val STEAM = "23456789BCDFGHJKMNPQRTVWXY"

    private fun hmac(secret: ByteArray, algo: Algo, counter: Long): ByteArray {
        val msg = ByteArray(8)
        var c = counter
        for (i in 7 downTo 0) { msg[i] = (c and 0xFF).toByte(); c = c shr 8 }
        val mac = Mac.getInstance(algo.mac)
        mac.init(SecretKeySpec(secret, algo.mac))
        return mac.doFinal(msg)
    }

    private fun truncate(h: ByteArray): Int {
        val o = h[h.size - 1].toInt() and 0x0F
        return ((h[o].toInt() and 0x7F) shl 24) or
            ((h[o + 1].toInt() and 0xFF) shl 16) or
            ((h[o + 2].toInt() and 0xFF) shl 8) or
            (h[o + 3].toInt() and 0xFF)
    }

    fun hotp(secret: ByteArray, algo: Algo, digits: Int, counter: Long): String {
        var pow = 1L
        repeat(digits) { pow *= 10 }
        return (truncate(hmac(secret, algo, counter)).toLong() % pow).toString().padStart(digits, '0')
    }

    fun code(secret: ByteArray, algo: Algo, digits: Int, period: Int, timeMillis: Long): String =
        hotp(secret, algo, digits, Math.floorDiv(timeMillis / 1000L, period.toLong()))

    fun steam(secret: ByteArray, timeMillis: Long): String {
        var bin = truncate(hmac(secret, Algo.SHA1, Math.floorDiv(timeMillis / 1000L, 30L)))
        val sb = StringBuilder()
        repeat(5) { sb.append(STEAM[bin % 26]); bin /= 26 }
        return sb.toString()
    }

    fun secondsLeft(period: Int, timeMillis: Long): Int =
        period - ((timeMillis / 1000L) % period).toInt()
}
