package com.ryovx.auth

import android.app.Activity
import android.app.KeyguardManager
import android.os.Build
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

class Gate(private val ctx: Context) {
    private val legacy = Build.VERSION.SDK_INT < Build.VERSION_CODES.R
    private var pendingLegacy: ((Boolean) -> Unit)? = null
    private var pendingStrong = false

        var lastError: String? = null

    private fun alias() = if (legacy) ALIAS_LEGACY else ALIAS

    fun secure(): Boolean = ctx.getSystemService(KeyguardManager::class.java).isDeviceSecure

    private fun gateCipher(): Cipher {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        fun create() {
            val b = KeyGenParameterSpec.Builder(alias(), KeyProperties.PURPOSE_ENCRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setUserAuthenticationRequired(true)
                .setInvalidatedByBiometricEnrollment(false)
            if (legacy) {
                @Suppress("DEPRECATION")
                b.setUserAuthenticationValidityDurationSeconds(LEGACY_WINDOW_SECONDS)
            } else {
                b.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
            }
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply { init(b.build()) }.generateKey()
        }
        if (!ks.containsAlias(alias())) create()
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        try {
            c.init(Cipher.ENCRYPT_MODE, ks.getKey(alias(), null) as SecretKey)
        } catch (e: KeyPermanentlyInvalidatedException) {
            ks.deleteEntry(alias()); create()
            c.init(Cipher.ENCRYPT_MODE, ks.getKey(alias(), null) as SecretKey)
        }
        return c
    }

    @Volatile var inCredential = false

    fun onCredentialResult(resultCode: Int) {
        inCredential = false
        val cb = pendingLegacy
        pendingLegacy = null
        if (cb == null) return
        if (resultCode != Activity.RESULT_OK) { lastError = "canceled"; cb(false); return }
        val ok = if (pendingStrong) {
            try { gateCipher().doFinal(ByteArray(1)) != null } catch (e: Exception) { lastError = e.javaClass.simpleName; false }
        } else true
        cb(ok)
    }

    private fun legacyPrompt(title: String, strong: Boolean, onResult: (Boolean) -> Unit) {
        val act = ctx as? Activity
        val km = ctx.getSystemService(KeyguardManager::class.java)
        @Suppress("DEPRECATION")
        val intent = km.createConfirmDeviceCredentialIntent(title, null)
        if (act == null || intent == null) { lastError = "unavailable"; onResult(false); return }
        pendingLegacy = onResult
        pendingStrong = strong
        inCredential = true
        try {
            @Suppress("DEPRECATION")
            act.startActivityForResult(intent, REQUEST_CODE)
        } catch (e: Exception) {
            pendingLegacy = null
            inCredential = false
            lastError = e.javaClass.simpleName
            onResult(false)
        }
    }

    fun prompt(title: String, strong: Boolean, onResult: (Boolean) -> Unit) {
        lastError = null
        if (legacy) { legacyPrompt(title, strong, onResult); return }
        modernPrompt(title, strong, onResult)
    }

    private fun modernPrompt(title: String, strong: Boolean, onResult: (Boolean) -> Unit) {
        val auth = BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.DEVICE_CREDENTIAL
        val cb = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                val ok = if (strong) {
                    val c = result.cryptoObject?.cipher
                    if (c == null) { lastError = "gate:nocrypto"; false }
                    else try { c.doFinal(ByteArray(1)) != null } catch (e: Exception) { lastError = "gate:" + e.javaClass.simpleName; false }
                } else true
                onResult(ok)
            }
            override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) { lastError = if (errorCode == 5 || errorCode == 10 || errorCode == 13) "canceled" else "auth:$errorCode"; onResult(false) }
        }
        try {
            val p = BiometricPrompt.Builder(ctx).setTitle(title).setAllowedAuthenticators(auth).build()
            val exec = ctx.mainExecutor
            if (strong) p.authenticate(BiometricPrompt.CryptoObject(gateCipher()), CancellationSignal(), exec, cb)
            else p.authenticate(CancellationSignal(), exec, cb)
        } catch (e: Exception) { lastError = "auth:" + e.javaClass.simpleName; onResult(false) }
    }

    companion object {
        private const val ALIAS = "ryovx_gate_v1"
        private const val ALIAS_LEGACY = "ryovx_gate_legacy_v1"
        const val REQUEST_CODE = 15
        private const val LEGACY_WINDOW_SECONDS = 15
    }
}
