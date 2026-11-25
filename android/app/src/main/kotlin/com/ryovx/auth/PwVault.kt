package com.ryovx.auth

import android.content.Context
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

class PwVault(context: Context) {
    private val file = File(context.filesDir, "vault.pw")
    private val tmp = File(context.filesDir, "vault.pwtmp")
    private var key: ByteArray? = null
    private var header: ByteArray? = null

    fun exists(): Boolean = file.exists()

    fun close() {
        key?.fill(0); key = null; header = null
    }

    fun delete() {
        close(); file.delete(); tmp.delete()
    }

    fun create(password: CharArray, list: List<Account>) {
        val salt = ByteArray(16).also(SecureRandom()::nextBytes)
        val h = ByteBuffer.allocate(24).put(MAGIC).putInt(ITERATIONS).put(salt).array()
        val k = derive(password, salt, ITERATIONS)
        key = k; header = h
        save(list)
    }

    fun open(password: CharArray): List<Account>? {
        if (!file.exists()) return null
        val raw = file.readBytes()
        if (raw.size < 24 + 12 + 16 || !raw.copyOfRange(0, 4).contentEquals(MAGIC)) return null
        val it = ByteBuffer.wrap(raw, 4, 4).int
        if (it !in 100_000..5_000_000) return null
        val h = raw.copyOfRange(0, 24)
        val k = derive(password, raw.copyOfRange(8, 24), it)
        return try {
            val c = Cipher.getInstance("AES/GCM/NoPadding")
            c.init(Cipher.DECRYPT_MODE, SecretKeySpec(k, "AES"), GCMParameterSpec(128, raw, 24, 12))
            c.updateAAD(h)
            val plain = c.doFinal(raw, 36, raw.size - 36)
            val list = Codec.fromJson(plain)
            Codec.services = Codec.servicesOf(plain)
            key = k; header = h
            list
        } catch (e: Exception) { k.fill(0); null }
    }

    fun matches(password: CharArray): Boolean {
        val h = header ?: return false
        val k = key ?: return false
        val it = ByteBuffer.wrap(h, 4, 4).int
        val d = derive(password, h.copyOfRange(8, 24), it)
        val same = MessageDigest.isEqual(d, k)
        d.fill(0)
        return same
    }

    fun save(list: List<Account>) {
        val k = key ?: throw IllegalStateException("closed")
        val h = header ?: throw IllegalStateException("closed")
        val iv = ByteArray(12).also(SecureRandom()::nextBytes)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, SecretKeySpec(k, "AES"), GCMParameterSpec(128, iv))
        c.updateAAD(h)
        val out = h + iv + c.doFinal(Codec.toJson(list))
        FileOutputStream(tmp).use { it.write(out); it.fd.sync() }
        Files.move(tmp.toPath(), file.toPath(), StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING)
    }

    private fun derive(password: CharArray, salt: ByteArray, it: Int): ByteArray {
        val spec = PBEKeySpec(password, salt, it, 256)
        try {
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        } finally { spec.clearPassword() }
    }

    companion object {
        private val MAGIC = byteArrayOf('R'.code.toByte(), 'Y'.code.toByte(), 'P'.code.toByte(), '1'.code.toByte())
        const val ITERATIONS = 600_000
        const val MIN_LENGTH = 10
    }
}
