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

/**
 * Encrypted account store. The AES-256-GCM key lives in Android Keystore (StrongBox when the
 * phone has it), cannot be read out of the secure hardware, and is bound to the user's screen
 * lock: it can only be used within [AUTH_WINDOW_SECONDS] after a successful biometric / PIN /
 * pattern / password check. Without a secure lock screen the key cannot be created, so the vault
 * fails closed. File = iv(12) | ciphertext+tag.
 *
 * load() throws on a missing key, a wrong key or a damaged file. It never returns an empty list
 * for an unreadable vault, so callers cannot overwrite data they failed to read.
 */
class Vault(context: Context) {
    private val file = File(context.filesDir, "vault.bin")
    private val tmp = File(context.filesDir, "vault.tmp")
    private val aad = "ryovx-vault-v2".toByteArray()

    /** Explicit, user-confirmed destructive reset: removes the unreadable vault file and its key. */
    fun reset() {
        file.delete(); tmp.delete()
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (ks.containsAlias(ALIAS)) ks.deleteEntry(ALIAS)
    }

    fun exists(): Boolean = file.exists()

    private fun key(create: Boolean): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        check(create) { "vault key missing" }
        fun gen(strongBox: Boolean): SecretKey {
            val b = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setUserAuthenticationRequired(true)
                .setUserAuthenticationParameters(AUTH_WINDOW_SECONDS, KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
                // Adding a fingerprint must not destroy the vault. Removing the screen lock still does.
                .setInvalidatedByBiometricEnrollment(false)
            if (strongBox) b.setIsStrongBoxBacked(true)
            val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            g.init(b.build())
            return g.generateKey()
        }
        return try { gen(true) } catch (e: StrongBoxUnavailableException) { gen(false) }
    }

    /** Throws UserNotAuthenticatedException when the auth window has lapsed. */
    fun load(): List<Account> {
        if (!file.exists()) return emptyList()
        val raw = file.readBytes()
        require(raw.size > 12 + 16) { "vault too short" }
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, raw, 0, 12))
        c.updateAAD(aad)
        return Codec.fromJson(c.doFinal(raw, 12, raw.size - 12))
    }

    /** Atomic: the old vault stays intact until the new one is fully written and synced. */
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
        const val AUTH_WINDOW_SECONDS = 30
    }
}
