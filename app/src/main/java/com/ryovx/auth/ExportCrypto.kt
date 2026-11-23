package com.ryovx.auth

import java.nio.ByteBuffer
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Backup file: "RYV1" | iterations(u32 BE) | salt(16) | iv(12) | AES-256-GCM ciphertext+tag.
 * Key = PBKDF2-HMAC-SHA256(password, salt, iterations). Header is authenticated as AAD.
 * Standard platform primitives only.
 */
object ExportCrypto {
    private val MAGIC = byteArrayOf('R'.code.toByte(), 'Y'.code.toByte(), 'V'.code.toByte(), '1'.code.toByte())
    const val DEFAULT_ITERATIONS = 600_000
    private const val MIN_IT = 100_000
    private const val MAX_IT = 5_000_000
    const val MIN_PASSWORD = 10

    private fun key(password: CharArray, salt: ByteArray, it: Int): SecretKeySpec {
        val spec = PBEKeySpec(password, salt, it, 256)
        try {
            val k = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            return SecretKeySpec(k, "AES")
        } finally { spec.clearPassword() }
    }

    fun encrypt(plain: ByteArray, password: CharArray, iterations: Int = DEFAULT_ITERATIONS): ByteArray {
        val rnd = SecureRandom()
        val salt = ByteArray(16).also(rnd::nextBytes)
        val iv = ByteArray(12).also(rnd::nextBytes)
        val header = ByteBuffer.allocate(4 + 4 + 16).put(MAGIC).putInt(iterations).put(salt).array()
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key(password, salt, iterations), GCMParameterSpec(128, iv))
        c.updateAAD(header)
        return header + iv + c.doFinal(plain)
    }

    /** Returns null for a wrong password, a damaged file, or an unknown format. */
    fun decrypt(file: ByteArray, password: CharArray): ByteArray? {
        if (file.size < 24 + 12 + 16) return null
        if (!file.copyOfRange(0, 4).contentEquals(MAGIC)) return null
        val it = ByteBuffer.wrap(file, 4, 4).int
        if (it !in MIN_IT..MAX_IT) return null
        val header = file.copyOfRange(0, 24)
        val salt = file.copyOfRange(8, 24)
        val iv = file.copyOfRange(24, 36)
        return try {
            val c = Cipher.getInstance("AES/GCM/NoPadding")
            c.init(Cipher.DECRYPT_MODE, key(password, salt, it), GCMParameterSpec(128, iv))
            c.updateAAD(header)
            c.doFinal(file, 36, file.size - 36)
        } catch (e: Exception) { null }
    }
}
