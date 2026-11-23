package com.ryovx.auth

import android.os.Bundle
import android.os.SystemClock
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
    var locked by mutableStateOf(gate.secure())
    var screen by mutableStateOf<Screen>(Screen.List)
    var vaultError by mutableStateOf(false)
    var revealedId by mutableStateOf<String?>(null)
    var message by mutableStateOf<String?>(null)
    var pendingImport: ByteArray? = null

    fun reload() {
        try { accounts = vault.load(); vaultError = false } catch (e: Exception) { accounts = emptyList(); vaultError = true }
    }
    fun save(list: kotlin.collections.List<Account>) { vault.save(list); accounts = list }
    fun lock() {
        if (!gate.secure()) return
        accounts = emptyList(); screen = Screen.List; revealedId = null; pendingImport = null; locked = true
    }
}

class MainActivity : ComponentActivity() {
    private lateinit var state: AppState
    private var stoppedAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Hide contents from screenshots, screen recording and the recent-apps preview.
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        enableEdgeToEdge()
        state = AppState(Vault(applicationContext), Gate(this))
        if (!state.locked) state.reload()
        setContent { RyovxTheme { RyovxApp(state, this) } }
    }

    override fun onStop() {
        super.onStop()
        stoppedAt = SystemClock.elapsedRealtime()
        state.revealedId = null
    }

    override fun onStart() {
        super.onStart()
        if (stoppedAt != 0L && SystemClock.elapsedRealtime() - stoppedAt > 60_000) state.lock()
    }
}
