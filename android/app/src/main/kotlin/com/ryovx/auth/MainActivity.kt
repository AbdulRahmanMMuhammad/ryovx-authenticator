package com.ryovx.auth

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.os.Bundle
import android.security.keystore.UserNotAuthenticatedException
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var vault: Vault
    private lateinit var gate: Gate
    private lateinit var ch: MethodChannel
    private var accounts: List<Account> = emptyList()
    private var open = false
    private var vaultError = false
    private var pendingExport: ByteArray? = null
    private var pendingImport: ByteArray? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        vault = Vault(applicationContext)
        gate = Gate(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ryovx/core")
        ch.setMethodCallHandler { call, result ->
            try { handle(call, result) } catch (e: Exception) { result.success(mapOf("ok" to false, "err" to (e.javaClass.simpleName))) }
        }
    }

    private fun wipe() {
        for (a in accounts) a.secret.fill(0)
        accounts = emptyList(); open = false
    }

    override fun onStop() {
        super.onStop()
        wipe()
        if (::ch.isInitialized) ch.invokeMethod("locked", null)
    }

    private fun persist(list: List<Account>, title: String, done: (Boolean, String?) -> Unit) {
        if (vaultError) { done(false, "vault"); return }
        try {
            vault.save(list); accounts = list; done(true, null)
        } catch (e: UserNotAuthenticatedException) {
            gate.prompt(title, false) { ok ->
                if (!ok) done(false, gate.lastError ?: "auth")
                else try { vault.save(list); accounts = list; done(true, null) } catch (e: Exception) { done(false, "save") }
            }
        } catch (e: Exception) { done(false, "save") }
    }

    private fun merge(add: List<Account>): List<Account> =
        accounts + add.filter { n -> accounts.none { it.sameKeyAs(n) } }

    private fun handle(call: MethodCall, r: MethodChannel.Result) {
        val title = call.argument<String>("title") ?: ""
        when (call.method) {
            "status" -> r.success(mapOf("secure" to gate.secure(), "open" to open, "vaultError" to vaultError))
            "unlock" -> {
                if (!gate.secure()) { r.success(mapOf("ok" to false, "err" to "nolock")); return }
                gate.prompt(title, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@prompt }
                    try {
                        accounts = vault.load(); vaultError = false; open = true
                        r.success(mapOf("ok" to true, "vaultError" to false))
                    } catch (e: UserNotAuthenticatedException) {
                        r.success(mapOf("ok" to false, "err" to "auth"))
                    } catch (e: Exception) {
                        accounts = emptyList(); vaultError = true; open = true
                        r.success(mapOf("ok" to true, "vaultError" to true))
                    }
                }
            }
            "lock" -> { wipe(); r.success(true) }
            "list" -> r.success(accounts.map { mapOf("id" to it.id, "issuer" to it.issuer, "name" to it.name, "type" to it.type) })
            "codes" -> {
                val now = System.currentTimeMillis()
                r.success(accounts.map {
                    mapOf("id" to it.id, "code" to it.code(now), "left" to it.left(now),
                        "period" to (if (it.type == "steam") 30 else if (it.type == "hotp") 0 else it.period))
                })
            }
            "add" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                val uri = call.argument<String>("uri")
                val a: Account? = if (uri != null) OtpUri.parse(uri) else {
                    val sec = Base32.decode(call.argument<String>("secret") ?: "")
                    val type = call.argument<String>("type") ?: "totp"
                    val digits = if (type == "steam") 5 else call.argument<Int>("digits") ?: 6
                    val period = call.argument<Int>("period") ?: 30
                    val algo = runCatching { Algo.valueOf(call.argument<String>("algo") ?: "SHA1") }.getOrNull()
                    if (sec == null || sec.isEmpty() || algo == null || digits !in 5..10 || period !in 5..300 ||
                        type !in setOf("totp", "hotp", "steam")) null
                    else Account(issuer = (call.argument<String>("issuer") ?: "").trim(), name = (call.argument<String>("name") ?: "").trim(),
                        secret = sec, algo = if (type == "steam") Algo.SHA1 else algo, digits = digits, period = period, type = type)
                }
                if (a == null || (a.issuer.isBlank() && a.name.isBlank())) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                if (accounts.any { it.sameKeyAs(a) }) { r.success(mapOf("ok" to false, "err" to "dup")); return }
                persist(accounts + a, title) { ok, err -> r.success(mapOf("ok" to ok, "err" to err)) }
            }
            "delete" -> {
                val id = call.argument<String>("id")
                persist(accounts.filter { it.id != id }, title) { ok, err -> r.success(mapOf("ok" to ok, "err" to err)) }
            }
            "hotpNext" -> {
                val a = accounts.firstOrNull { it.id == call.argument<String>("id") }
                if (a == null) { r.success(mapOf("ok" to false, "err" to "none")); return }
                a.counter += 1
                persist(accounts, title) { ok, err -> if (!ok) a.counter -= 1; r.success(mapOf("ok" to ok, "err" to err)) }
            }
            "reveal" -> {
                val a = accounts.firstOrNull { it.id == call.argument<String>("id") }
                if (a == null || !open) { r.success(mapOf("ok" to false, "err" to "none")); return }
                gate.prompt(title, true) { ok ->
                    if (ok) r.success(mapOf("ok" to true, "secret" to Base32.encode(a.secret), "uri" to a.toUri()))
                    else r.success(mapOf("ok" to false, "err" to gate.lastError))
                }
            }
            "export" -> {
                val pw = call.argument<String>("pw") ?: ""
                if (!open || accounts.isEmpty() || pw.length < 10) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                gate.prompt(title, true) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@prompt }
                    val plain = try { Codec.toJson(accounts) } catch (e: Exception) { null }
                    if (plain == null) { r.success(mapOf("ok" to false, "err" to "crypto")); return@prompt }
                    Thread {
                        val chars = pw.toCharArray()
                        val data = try { ExportCrypto.encrypt(plain, chars) } catch (e: Exception) { null }
                        chars.fill('0')
                        plain.fill(0)
                        runOnUiThread {
                            if (data == null) r.success(mapOf("ok" to false, "err" to "crypto"))
                            else {
                                pendingExport = data
                                val i = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                                    .setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE, "ryovx-backup.ryovx")
                                startActivityForResult(i, 11)
                                r.success(mapOf("ok" to true))
                            }
                        }
                    }.start()
                }
            }
            "pickImport" -> {
                val i = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                startActivityForResult(i, 12)
                r.success(mapOf("ok" to true))
            }
            "hasImport" -> r.success(pendingImport != null)
            "cancelImport" -> { pendingImport = null; r.success(true) }
            "importGo" -> {
                val data = pendingImport
                val pw = call.argument<String>("pw") ?: ""
                if (data == null || !open) { r.success(mapOf("ok" to false, "err" to "none")); return }
                Thread {
                    val chars = pw.toCharArray()
                    val list = ExportCrypto.decrypt(data, chars)?.let { runCatching { Codec.fromJson(it) }.getOrNull() }
                    chars.fill('0')
                    runOnUiThread {
                        if (list == null) { r.success(mapOf("ok" to false, "err" to "bad")); return@runOnUiThread }
                        val merged = merge(list)
                        val n = merged.size - accounts.size
                        persist(merged, title) { ok, err -> if (ok) pendingImport = null; r.success(mapOf("ok" to ok, "err" to err, "added" to n)) }
                    }
                }.start()
            }
            "migrate" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                val res = Migration.parse(call.argument<String>("link") ?: "")
                if (res == null || res.accounts.isEmpty()) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                val merged = merge(res.accounts)
                val n = merged.size - accounts.size
                persist(merged, title) { ok, err -> r.success(mapOf("ok" to ok, "err" to err, "added" to n, "skipped" to res.skipped)) }
            }
            "copy" -> {
                val text = call.argument<String>("text") ?: ""
                val cm = getSystemService(ClipboardManager::class.java)
                val clip = ClipData.newPlainText("code", text)
                clip.description.extras = PersistableBundle().apply { putBoolean("android.content.extra.IS_SENSITIVE", true) }
                cm.setPrimaryClip(clip)
                val ts = cm.primaryClipDescription?.timestamp ?: -1L
                Handler(Looper.getMainLooper()).postDelayed({
                    try {
                        val d = cm.primaryClipDescription
                        val cur = cm.primaryClip
                        if (ts > 0 && d != null && d.timestamp == ts && cur != null && cur.itemCount > 0 && cur.getItemAt(0).text?.toString() == text) cm.clearPrimaryClip()
                    } catch (e: Exception) {}
                }, 30_000)
                r.success(true)
            }
            "resetVault" -> { vault.reset(); accounts = emptyList(); vaultError = false; r.success(true) }
            "getPrefs" -> {
                val p = getSharedPreferences("ryovx_prefs", MODE_PRIVATE)
                r.success(mapOf("theme" to p.getString("theme", "system"), "lang" to p.getString("lang", "system")))
            }
            "setPref" -> {
                getSharedPreferences("ryovx_prefs", MODE_PRIVATE).edit()
                    .putString(call.argument<String>("key"), call.argument<String>("value")).apply()
                r.success(true)
            }
            else -> r.notImplemented()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uri = data?.data
        if (requestCode == 11) {
            val bytes = pendingExport
            pendingExport = null
            var ok = false
            if (resultCode == RESULT_OK && uri != null && bytes != null) {
                ok = try { contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes) }; true } catch (e: Exception) { false }
            }
            if (resultCode == RESULT_OK) ch.invokeMethod("exported", ok)
        } else if (requestCode == 12) {
            if (resultCode != RESULT_OK || uri == null) return
            val max = 2_000_000
            val bytes = try { contentResolver.openInputStream(uri)?.use { it.readNBytes(max + 1) } } catch (e: Exception) { null }
            if (bytes == null || bytes.isEmpty() || bytes.size > max) ch.invokeMethod("picked", if (bytes != null && bytes.size > max) "big" else "bad")
            else { pendingImport = bytes; ch.invokeMethod("picked", "ok") }
        }
    }
}
