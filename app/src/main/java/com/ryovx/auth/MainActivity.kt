package com.ryovx.auth

import android.os.Bundle
import android.security.keystore.UserNotAuthenticatedException
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

sealed class Screen {
    object List : Screen()
    object Add : Screen()
    class Detail(val id: String) : Screen()
    object Settings : Screen()
    object Export : Screen()
    object ImportPw : Screen()
}

class AppState(val vault: Vault, val gate: Gate) {
    var accounts by mutableStateOf<kotlin.collections.List<Account>>(emptyList())
    var secure by mutableStateOf(gate.secure())
    var locked by mutableStateOf(true)
    var screen by mutableStateOf<Screen>(Screen.List)
    /** True when the stored vault exists but could not be read. Writes are blocked so it is never overwritten. */
    var vaultError by mutableStateOf(false)
    var revealedId by mutableStateOf<String?>(null)
    var message by mutableStateOf<String?>(null)
    var pendingImport: ByteArray? = null
    /** Encrypted (backup-password) export bytes waiting for the file picker. No plaintext secrets. */
    var pendingExport: ByteArray? = null
    var confirmReset by mutableStateOf(false)
    var authTitle = ""
    var errSave = ""

    /** Called right after a successful unlock. Returns true when the vault is now open. */
    fun openVault(): Boolean {
        return try {
            accounts = vault.load(); vaultError = false; revealedId = null; locked = false; true
        } catch (e: UserNotAuthenticatedException) {
            false
        } catch (e: Exception) {
            accounts = emptyList(); vaultError = true; revealedId = null; locked = false; true
        }
    }

    /** Persist then run [after]. Re-asks for the screen lock if the auth window lapsed. Never writes over an unreadable vault. */
    fun save(list: kotlin.collections.List<Account>, after: () -> Unit = {}) {
        if (vaultError) { message = errSave; return }
        fun attempt(retry: Boolean) {
            try {
                vault.save(list); accounts = list; after()
            } catch (e: UserNotAuthenticatedException) {
                if (retry) gate.prompt(authTitle, strong = false) { ok -> if (ok) attempt(false) else message = errSave }
                else message = errSave
            } catch (e: Exception) { message = errSave }
        }
        attempt(true)
    }

    /** User-confirmed: erase the unreadable vault and key so the app is usable again (restore from backup afterwards). */
    fun resetVault() {
        try { vault.reset(); accounts = emptyList(); vaultError = false; confirmReset = false; message = null }
        catch (e: Exception) { message = errSave }
    }

    fun lock() {
        for (a in accounts) a.secret.fill(0)
        accounts = emptyList(); screen = Screen.List; revealedId = null; pendingImport = null; confirmReset = false; locked = true
    }
}

class MainActivity : ComponentActivity() {
    private lateinit var state: AppState

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Hide contents from screenshots, screen recording and the recent-apps preview.
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        enableEdgeToEdge()
        state = AppState(Vault(applicationContext), Gate(this))
        state.authTitle = getString(R.string.unlock_prompt)
        state.errSave = getString(R.string.err_save)
        setContent { RyovxTheme { RyovxApp(state, this) } }
    }

    override fun onStop() {
        super.onStop()
        // Leaving the app always wipes decrypted keys from memory at once, including for file pickers.
        // Export is encrypted with the backup password before the picker opens, so it needs no secrets afterwards.
        state.lock()
    }

    override fun onStart() {
        super.onStart()
        state.secure = state.gate.secure()
        if (!state.secure) state.lock()
    }
}
