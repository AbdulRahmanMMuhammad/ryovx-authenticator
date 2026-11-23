package com.ryovx.auth

import android.app.KeyguardManager
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

/**
 * Screen-lock / biometric gate. Reveal and export use a Keystore key that requires a fresh
 * authentication for every use, and the result is only accepted if that key operation succeeds,
 * so it is proved by the secure hardware rather than only by an app-side flag.
 */
class Gate(private val ctx: Context) {
    private val auth = BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.DEVICE_CREDENTIAL

    fun secure(): Boolean = ctx.getSystemService(KeyguardManager::class.java).isDeviceSecure

    private fun gateCipher(): Cipher {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        fun create() {
            val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setUserAuthenticationRequired(true)
                .setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
                .setInvalidatedByBiometricEnrollment(true)
                .build()
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply { init(spec) }.generateKey()
        }
        if (!ks.containsAlias(ALIAS)) create()
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        try {
            c.init(Cipher.ENCRYPT_MODE, ks.getKey(ALIAS, null) as SecretKey)
        } catch (e: KeyPermanentlyInvalidatedException) {
            ks.deleteEntry(ALIAS); create()
            c.init(Cipher.ENCRYPT_MODE, ks.getKey(ALIAS, null) as SecretKey)
        }
        return c
    }

    /** strong = true: per-use hardware-checked authentication (reveal, export). */
    fun prompt(title: String, strong: Boolean, onResult: (Boolean) -> Unit) {
        val cb = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                val ok = if (strong) {
                    try { result.cryptoObject?.cipher?.doFinal(ByteArray(1)) != null } catch (e: Exception) { false }
                } else true
                onResult(ok)
            }
            override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) = onResult(false)
        }
        try {
            val p = BiometricPrompt.Builder(ctx).setTitle(title).setAllowedAuthenticators(auth).build()
            val exec = ctx.mainExecutor
            if (strong) p.authenticate(BiometricPrompt.CryptoObject(gateCipher()), CancellationSignal(), exec, cb)
            else p.authenticate(CancellationSignal(), exec, cb)
        } catch (e: Exception) { onResult(false) }
    }

    companion object { private const val ALIAS = "ryovx_gate_v1" }
}
