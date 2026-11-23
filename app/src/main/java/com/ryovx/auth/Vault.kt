package com.ryovx.auth

import android.content.Context
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Encrypted account store. The AES-256-GCM key lives in Android Keystore (StrongBox when the
 * phone has it) and cannot be read out of the secure hardware. File = iv(12) | ciphertext+tag.
 */
class Vault(context: Context) {
    private val file = File(context.filesDir, "vault.bin")
    private val aad = "ryovx-vault-v1".toByteArray()

    private fun key(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        fun gen(strongBox: Boolean): SecretKey {
            val b = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
            if (strongBox && Build.VERSION.SDK_INT >= 28) b.setIsStrongBoxBacked(true)
            val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            g.init(b.build())
            return g.generateKey()
        }
        return try { gen(true) } catch (e: StrongBoxUnavailableException) { gen(false) } catch (e: Exception) { gen(false) }
    }

    fun load(): List<Account> {
        if (!file.exists()) return emptyList()
        val raw = file.readBytes()
        require(raw.size > 12 + 16)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, raw, 0, 12))
        c.updateAAD(aad)
        return Codec.fromJson(c.doFinal(raw, 12, raw.size - 12))
    }

    fun save(list: List<Account>) {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key())
        c.updateAAD(aad)
        val out = c.iv + c.doFinal(Codec.toJson(list))
        val tmp = File(file.parentFile, "vault.tmp")
        tmp.writeBytes(out)
        if (!tmp.renameTo(file)) { file.delete(); check(tmp.renameTo(file)) }
    }

    companion object { private const val ALIAS = "ryovx_vault_v1" }
}
