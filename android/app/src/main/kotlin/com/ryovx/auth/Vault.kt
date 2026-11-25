package com.ryovx.auth

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import java.io.File
import java.io.FileOutputStream
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class Vault(context: Context, var auth: Boolean = true) {
    private val file = File(context.filesDir, "vault.bin")
    private val tmp = File(context.filesDir, "vault.tmp")
    private val aad = "ryovx-vault-v2".toByteArray()

        fun reset() {
        file.delete(); tmp.delete()
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (ks.containsAlias(ALIAS)) ks.deleteEntry(ALIAS)
        if (ks.containsAlias(ALIAS_OPEN)) ks.deleteEntry(ALIAS_OPEN)
    }

    fun dropKey(authKey: Boolean) {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val a = if (authKey) ALIAS else ALIAS_OPEN
        if (ks.containsAlias(a)) ks.deleteEntry(a)
    }

    fun exists(): Boolean = file.exists()

    private fun key(create: Boolean): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val alias = if (auth) ALIAS else ALIAS_OPEN
        (ks.getKey(alias, null) as? SecretKey)?.let { return it }
        check(create) { "vault key missing" }
        fun gen(strongBox: Boolean): SecretKey {
            val b = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
            if (auth) {
                b.setUserAuthenticationRequired(true)
                    .setUserAuthenticationParameters(AUTH_WINDOW_SECONDS, KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
                    .setInvalidatedByBiometricEnrollment(false)
            }
            if (strongBox) b.setIsStrongBoxBacked(true)
            val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            g.init(b.build())
            return g.generateKey()
        }
        return try { gen(true) } catch (e: StrongBoxUnavailableException) { gen(false) }
    }

    fun load(): List<Account> {
        if (!file.exists()) return emptyList()
        val raw = file.readBytes()
        require(raw.size > 12 + 16) { "vault too short" }
        val first = auth
        try {
            return decrypt(raw)
        } catch (e: Exception) {
            auth = !first
            try {
                val out = decrypt(raw)
                return out
            } catch (e2: Exception) {
                auth = first
                throw e
            }
        }
    }

    private fun decrypt(raw: ByteArray): List<Account> {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, raw, 0, 12))
        c.updateAAD(aad)
        val plain = c.doFinal(raw, 12, raw.size - 12)
        val list = Codec.fromJson(plain)
        Codec.services = Codec.servicesOf(plain)
        return list
    }

        fun save(list: List<Account>) {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key(true))
        c.updateAAD(aad)
        val out = c.iv + c.doFinal(Codec.toJson(list))
        FileOutputStream(tmp).use { it.write(out); it.fd.sync() }
        Files.move(tmp.toPath(), file.toPath(), StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING)
    }

    companion object {
        private const val ALIAS = "ryovx_vault_v2"
        private const val ALIAS_OPEN = "ryovx_vault_open_v1"
        const val AUTH_WINDOW_SECONDS = 30
    }
}
