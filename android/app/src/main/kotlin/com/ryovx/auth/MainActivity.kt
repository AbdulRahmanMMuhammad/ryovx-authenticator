package com.ryovx.auth

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Intent
import java.io.File
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.os.Bundle
import android.security.keystore.UserNotAuthenticatedException
import android.view.WindowManager
import java.util.concurrent.Executors
import java.util.concurrent.locks.ReentrantLock
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var vault: Vault
    private lateinit var gate: Gate
    private lateinit var pw: PwVault
    private var external = false
    private val lockout by lazy { PwLockout(PrefLockStore(prefs())) }
    private val lockHandler = Handler(Looper.getMainLooper())
    private val externalLock = Runnable {
        if (external || gate.inCredential) {
            external = false
            gate.inCredential = false
            wipe()
            if (::ch.isInitialized) ch.invokeMethod("locked", null)
        }
    }
    private lateinit var ch: MethodChannel
    @Volatile private var accounts: List<Account> = emptyList()
    @Volatile private var open = false
    @Volatile private var vaultError = false
    @Volatile private var epoch = 0
    private val io = Executors.newSingleThreadExecutor()
    private val stateLock = ReentrantLock()
    private val lockTimer = object : Timer {
        override fun after(ms: Long, r: Runnable) { lockHandler.postDelayed(r, ms) }
        override fun cancel(r: Runnable) { lockHandler.removeCallbacks(r) }
    }
    private val queue = SerialQueue(lockTimer, 120_000L)

    private fun <T> bg(work: () -> T, fallback: T, done: (T) -> Unit) {
        io.execute {
            val v = try { work() } catch (e: Throwable) { fallback }
            lockHandler.post { done(v) }
        }
    }

    private var pendingExport: ByteArray? = null
    private var pendingImport: ByteArray? = null
    private var pendingScan: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        io.execute { try { java.security.KeyStore.getInstance("AndroidKeyStore").load(null); javax.crypto.Cipher.getInstance("AES/GCM/NoPadding") } catch (e: Exception) {} }
        vault = Vault(applicationContext, getSharedPreferences("ryovx_prefs", MODE_PRIVATE).getString("lock", "device") == "device")
        gate = Gate(this)
        pw = PwVault(applicationContext)
    }

    private fun prefs() = getSharedPreferences("ryovx_prefs", MODE_PRIVATE)
    private fun mode() = prefs().getString("lock", "device") ?: "device"
    private fun pwMode() = mode() == "password"
    private fun noLock() = mode() == "none"
    private fun reauthOn() = prefs().getString("reauth", "on") != "off"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ryovx/core")
        ch.setMethodCallHandler { call, result ->
            try { handle(call, result) } catch (e: Exception) { result.success(mapOf("ok" to false, "err" to (e.javaClass.simpleName))) }
        }
    }

    private fun wipe() {
        stateLock.lock()
        try {
            epoch++
            pendingExport?.fill(0); pendingExport = null
            pendingImport?.fill(0); pendingImport = null
            for (a in accounts) a.secret.fill(0)
            accounts = emptyList(); open = false
            Codec.services = ""
            pw.close()
        } finally { stateLock.unlock() }
    }

    private var stoppedAt = -1L
    private var stoppedDelay = 0L
    private val bgLock = Runnable { lockNow() }

    private fun lockNow() {
        lockHandler.removeCallbacks(bgLock)
        stoppedAt = -1L
        wipe()
        if (::ch.isInitialized) ch.invokeMethod("locked", null)
    }

    override fun onStart() {
        super.onStart()
        lockHandler.removeCallbacks(externalLock)
        lockHandler.removeCallbacks(bgLock)
        external = false
        if (stoppedAt >= 0) {
            val gone = android.os.SystemClock.elapsedRealtime() - stoppedAt
            val d = stoppedDelay
            stoppedAt = -1L
            if (open && LockPolicy.expired(d, gone)) lockNow()
        }
    }

    override fun onStop() {
        super.onStop()
        if (external || gate.inCredential) {
            lockHandler.removeCallbacks(externalLock)
            lockHandler.postDelayed(externalLock, 180_000L)
            return
        }
        val d = LockPolicy.delayMs(prefs().getString("ltime", "now"))
        if (d == 0L || !open) { lockNow(); return }
        stoppedAt = android.os.SystemClock.elapsedRealtime()
        stoppedDelay = d
        if (d > 0) lockHandler.postDelayed(bgLock, d)
    }

    private fun persist(list: List<Account>, title: String, done: (Boolean, String?) -> Unit) {
        if (vaultError) { done(false, "vault"); return }
        val plain = try { Codec.toJson(list) } catch (e: Exception) { done(false, "save"); return }
        val usePw = pwMode()
        val at = epoch
        fun write(): String? {
            stateLock.lock()
            return try {
                if (at != epoch) "save"
                else {
                    if (usePw) pw.save(list) else vault.saveBytes(plain)
                    null
                }
            } catch (e: UserNotAuthenticatedException) {
                if (usePw) "save" else "auth"
            } catch (e: Exception) { "save" } finally { stateLock.unlock() }
        }
        fun commit() { if (at == epoch) accounts = list }
        bg(::write, "save") { err ->
            if (err == null) { commit(); done(true, null) }
            else if (err == "auth") {
                gate.prompt(title, false) { ok ->
                    if (!ok) done(false, gate.lastError ?: "auth")
                    else bg(::write, "save") { e2 -> if (e2 == null) { commit(); done(true, null) } else done(false, "save") }
                }
            } else done(false, err)
        }
    }

    private fun sens(title: String, call: MethodCall, force: Boolean, cb: (Boolean) -> Unit) {
        if (noLock() || (!force && !reauthOn())) { cb(true); return }
        if (pwMode()) {
            val p = (call.argument<String>("appPw") ?: "").toCharArray()
            Thread {
                val ok = p.isNotEmpty() && pw.matches(p)
                p.fill('0')
                runOnUiThread {
                    if (!ok) gate.lastError = "badpw"
                    cb(ok)
                }
            }.start()
        } else gate.prompt(title, true, cb)
    }

    private fun snapshot(at: Int, ids: List<String>?): List<Account>? {
        stateLock.lock()
        try {
            if (!open || at != epoch) return null
            return pick(ids).map { it.copyOf() }
        } finally { stateLock.unlock() }
    }

    private fun zero(l: List<Account>) { for (a in l) a.secret.fill(0) }

    private fun pick(ids: List<String>?): List<Account> =
        if (ids == null || ids.isEmpty()) accounts else accounts.filter { it.id in ids }

    private fun wipeStorage(): String {
        epoch++
        val next = LockPolicy.afterWipe(mode())
        stateLock.lock()
        try {
            for (a in accounts) a.secret.fill(0)
            Codec.services = ""
            pendingExport?.fill(0); pendingExport = null
            pendingImport?.fill(0); pendingImport = null
            vault.reset(); pw.delete()
        } finally { stateLock.unlock() }
        prefs().edit().putString("lock", next).commit()
        vault.auth = LockPolicy.authFor(next)
        accounts = emptyList(); vaultError = false
        return next
    }

    private fun loadVault(r: MethodChannel.Result) {
        val at = epoch
        bg({
            try { Pair(vault.load(), null as Exception?) } catch (e: Exception) { Pair(null, e) }
        }, Pair(null, RuntimeException())) { res ->
            val l = res.first
            val e = res.second
            if (l != null && at == epoch) {
                accounts = l; vaultError = false; open = true
                val recovered = if (vault.auth) "device" else "none"
                if (mode() != "password" && mode() != recovered) prefs().edit().putString("lock", recovered).apply()
                r.success(mapOf("ok" to true, "vaultError" to false))
            } else if (e is UserNotAuthenticatedException) {
                r.success(mapOf("ok" to false, "err" to "auth"))
            } else if (e != null) {
                accounts = emptyList(); vaultError = true; open = true
                r.success(mapOf("ok" to true, "vaultError" to true))
            } else r.success(mapOf("ok" to false, "err" to "locked"))
        }
    }

    private fun merge(add: List<Account>): List<Account> =
        accounts + add.filter { n -> accounts.none { it.sameKeyAs(n) } }

    private val ordered = setOf("add", "delete", "setTags", "update", "hotpNext", "migrate", "setServices", "importGo")

    private fun handle(call: MethodCall, r: MethodChannel.Result) {
        if (call.method in ordered) queue.add(r) { rr -> dispatch(call, rr) }
        else dispatch(call, r)
    }

    private fun dispatch(call: MethodCall, r: MethodChannel.Result) {
        val title = call.argument<String>("title") ?: ""
        when (call.method) {
            "status" -> r.success(mapOf("secure" to (pwMode() || noLock() || gate.secure()), "open" to open, "vaultError" to vaultError,
                "mode" to mode(), "wait" to lockout.waitSeconds()))
            "unlock" -> {
                if (pwMode()) {
                    if (lockout.blocked()) { r.success(mapOf("ok" to false, "err" to "wait", "wait" to lockout.waitSeconds())); return }
                    if (!pw.exists()) { accounts = emptyList(); vaultError = true; open = true; r.success(mapOf("ok" to true, "vaultError" to true)); return }
                    val chars = (call.argument<String>("pw") ?: "").toCharArray()
                    Thread {
                        val l = pw.open(chars)
                        chars.fill('0')
                        runOnUiThread {
                            if (l == null) {
                                lockout.fail()
                                r.success(mapOf("ok" to false, "err" to "badpw", "wait" to lockout.waitSeconds()))
                            } else {
                                lockout.ok()
                                accounts = l; vaultError = false; open = true
                                r.success(mapOf("ok" to true, "vaultError" to false))
                            }
                        }
                    }.start()
                    return
                }
                if (noLock()) { loadVault(r); return }
                if (!gate.secure()) { r.success(mapOf("ok" to false, "err" to "nolock")); return }
                gate.prompt(title, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@prompt }
                    loadVault(r)
                }
            }
            "lock" -> { wipe(); r.success(true) }
            "list" -> r.success(accounts.map { mapOf("id" to it.id, "issuer" to it.issuer, "name" to it.name, "type" to it.type, "tags" to it.tags, "note" to it.note) })
            "codes" -> {
                val now = System.currentTimeMillis()
                r.success(accounts.map {
                    mapOf("id" to it.id, "code" to it.code(now), "left" to it.left(now),
                        "next" to (if (it.type == "totp") it.code(now + it.period * 1000L) else ""),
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
                val ids = call.argument<List<String>>("ids") ?: listOfNotNull(call.argument<String>("id"))
                if (!open || ids.isEmpty()) { r.success(mapOf("ok" to false, "err" to "none")); return }
                sens(title, call, false) { ok ->
                    if (!ok) r.success(mapOf("ok" to false, "err" to gate.lastError))
                    else persist(accounts.filter { it.id !in ids }, title) { ok2, err -> r.success(mapOf("ok" to ok2, "err" to err)) }
                }
            }
            "setTags" -> {
                val ids = call.argument<List<String>>("ids") ?: emptyList()
                val tags = (call.argument<List<String>>("tags") ?: emptyList()).map { it.trim().take(24) }.filter { it.isNotEmpty() }.distinct()
                val mode = call.argument<String>("mode") ?: "set"
                if (!open || ids.isEmpty()) { r.success(mapOf("ok" to false, "err" to "none")); return }
                val before = accounts.associate { it.id to it.tags }
                for (a in accounts) if (a.id in ids) a.tags = when (mode) {
                    "add" -> (a.tags + tags).distinct()
                    "remove" -> a.tags.filter { it !in tags }
                    else -> tags
                }
                persist(accounts, title) { ok, err ->
                    if (!ok) for (a in accounts) a.tags = before[a.id] ?: a.tags
                    r.success(mapOf("ok" to ok, "err" to err))
                }
            }
            "update" -> {
                val a = accounts.firstOrNull { it.id == call.argument<String>("id") }
                val issuer = (call.argument<String>("issuer") ?: "").trim().take(80)
                val name = (call.argument<String>("name") ?: "").trim().take(120)
                if (!open || a == null || name.isEmpty()) { r.success(mapOf("ok" to false, "err" to "none")); return }
                if (accounts.any { it !== a && it.issuer == issuer && it.name == name && it.secret.contentEquals(a.secret) }) { r.success(mapOf("ok" to false, "err" to "dup")); return }
                val bi = a.issuer
                val bn = a.name
                val bnote = a.note
                a.issuer = issuer
                a.name = name
                call.argument<String>("note")?.let { a.note = it.trim().take(500) }
                persist(accounts, title) { ok, err ->
                    if (!ok) { a.issuer = bi; a.name = bn; a.note = bnote }
                    r.success(mapOf("ok" to ok, "err" to err))
                }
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
                sens(title, call, false) { ok ->
                    if (ok) r.success(mapOf("ok" to true, "secret" to Base32.encode(a.secret), "uri" to a.toUri()))
                    else r.success(mapOf("ok" to false, "err" to gate.lastError))
                }
            }
            "export" -> {
                val pw = call.argument<String>("pw") ?: ""
                val ids = call.argument<List<String>>("ids")
                if (!open || pick(ids).isEmpty() || pw.length < 10) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                val at = epoch
                sens(title, call, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val sel = snapshot(at, ids)
                    if (sel == null || sel.isEmpty()) { r.success(mapOf("ok" to false, "err" to "locked")); return@sens }
                    val plain = try { Codec.toJson(sel) } catch (e: Exception) { null } finally { zero(sel) }
                    if (plain == null) { r.success(mapOf("ok" to false, "err" to "crypto")); return@sens }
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
                                    .setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE, "ryovx-backup.rac")
                                external = true
                                startActivityForResult(i, 11)
                                r.success(mapOf("ok" to true))
                            }
                        }
                    }.start()
                }
            }
            "plainExport" -> {
                val fmt = call.argument<String>("format") ?: ""
                val ids = call.argument<List<String>>("ids")
                val name = PlainFormats.formats[fmt]
                if (!open || name == null || PlainFormats.usable(fmt, pick(ids)).isEmpty()) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                val at = epoch
                sens(title, call, true) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val sel = snapshot(at, ids)
                    if (sel == null) { r.success(mapOf("ok" to false, "err" to "locked")); return@sens }
                    val data = try { PlainFormats.build(fmt, sel) } finally { zero(sel) }
                    if (data == null) { r.success(mapOf("ok" to false, "err" to "invalid")); return@sens }
                    val skipped = sel.size - PlainFormats.usable(fmt, sel).size
                    pendingExport = data
                    val i = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/json").putExtra(Intent.EXTRA_TITLE, name)
                    external = true
                    startActivityForResult(i, 11)
                    r.success(mapOf("ok" to true, "skipped" to skipped))
                }
            }
            "a11yState" -> {
                val flat = android.provider.Settings.Secure.getString(contentResolver, android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
                val me = android.content.ComponentName(this, RyovxA11y::class.java)
                val on = flat.split(':').any { android.content.ComponentName.unflattenFromString(it) == me }
                r.success(mapOf("ok" to true, "supported" to true, "enabled" to on))
            }
            "a11ySetup" -> {
                external = true
                val ok = try { startActivity(Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)); true } catch (e: Exception) { false }
                r.success(mapOf("ok" to ok))
            }
            "a11yOff" -> {
                val s = A11yBridge.service
                val ok = s != null && try { s.disableSelf(); true } catch (e: Exception) { false }
                A11yBridge.clear()
                r.success(mapOf("ok" to ok))
            }
            "vibrate" -> {
                if (prefs().getString("haptic", "on") != "off") {
                    try {
                        val v = if (android.os.Build.VERSION.SDK_INT >= 31) getSystemService(android.os.VibratorManager::class.java).defaultVibrator
                            else @Suppress("DEPRECATION") getSystemService(android.os.Vibrator::class.java)
                        if (v != null && v.hasVibrator()) {
                            if (android.os.Build.VERSION.SDK_INT >= 26) v.vibrate(android.os.VibrationEffect.createOneShot(35, android.os.VibrationEffect.DEFAULT_AMPLITUDE))
                            else @Suppress("DEPRECATION") v.vibrate(35)
                        }
                    } catch (e: Exception) {}
                }
                r.success(true)
            }
            "pickImport" -> {
                val i = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                external = true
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
                    val plainIn = ExportCrypto.decrypt(data, chars)
                    val list = plainIn?.let { runCatching { Codec.fromJson(it) }.getOrNull() }
                    val incoming = plainIn?.let { Codec.servicesOf(it) } ?: ""
                    chars.fill('0')
                    runOnUiThread {
                        if (list == null) { r.success(mapOf("ok" to false, "err" to "bad")); return@runOnUiThread }
                        val merged = merge(list)
                        val n = merged.size - accounts.size
                        val prevSv = Codec.services
                        Codec.services = Codec.mergeServices(prevSv, incoming)
                        persist(merged, title) { ok, err ->
                            if (ok) pendingImport = null else Codec.services = prevSv
                            r.success(mapOf("ok" to ok, "err" to err, "added" to n))
                        }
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
            "resetVault" -> bg(::wipeStorage, mode()) { m -> r.success(mapOf("ok" to true, "mode" to m)) }
            "eraseAll" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                sens(title, call, true) { ok ->
                    if (!ok) r.success(mapOf("ok" to false, "err" to gate.lastError))
                    else bg(::wipeStorage, mode()) { m -> r.success(mapOf("ok" to true, "mode" to m)) }
                }
            }
            "getPrefs" -> {
                val p = prefs()
                r.success(mapOf("theme" to p.getString("theme", "system"), "lang" to p.getString("lang", "system"),
                    "lock" to p.getString("lock", "device"), "reauth" to p.getString("reauth", "on"),
                    "onboarded" to p.getString("onboarded", "no"), "tags" to p.getString("tags", ""),
                    "consent" to p.getString("consent", "no"), "view" to p.getString("view", "list"),
                    "anim" to p.getString("anim", "on"), "sort" to p.getString("sort", "added"), "icons" to p.getString("icons", "on"), "hide" to p.getString("hide", "off"), "big" to p.getString("big", "off"), "backup" to p.getString("backup", ""), "bsnooze" to p.getString("bsnooze", ""), "ltime" to p.getString("ltime", "now"), "haptic" to p.getString("haptic", "on"), "svc" to p.getString("svc", ""), "order" to p.getString("order", "")))
            }
            "setPref" -> {
                val k = call.argument<String>("key") ?: ""
                if (k !in setOf("theme", "lang", "reauth", "onboarded", "tags", "consent", "view", "icons", "svc", "anim", "sort", "backup", "bsnooze", "hide", "big", "ltime", "haptic", "order")) { r.success(false); return }
                prefs().edit().putString(k, call.argument<String>("value")).apply()
                r.success(true)
            }
            "interopExport" -> {
                val ids = call.argument<List<String>>("ids")
                if (!open || pick(ids).isEmpty()) { r.success(mapOf("ok" to false, "err" to "none")); return }
                val at = epoch
                sens(title, call, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val sel = snapshot(at, ids)
                    if (sel == null) { r.success(mapOf("ok" to false, "err" to "locked")); return@sens }
                    val e = try { Migration.encode(sel) } finally { zero(sel) }
                    r.success(mapOf("ok" to e.links.isNotEmpty(), "links" to e.links, "skipped" to e.skipped, "err" to (if (e.links.isEmpty()) "none" else null)))
                }
            }
            "getServices" -> {
                if (!open) { r.success(mapOf("ok" to false)); return }
                r.success(mapOf("ok" to true, "svc" to Codec.services))
            }
            "setServices" -> {
                if (!open || vaultError) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                val prev = Codec.services
                val next = Codec.cleanServices(call.argument<String>("svc") ?: "").let { if (it.length() == 0) "" else it.toString() }
                Codec.services = next
                persist(accounts, title) { ok, err ->
                    if (!ok) Codec.services = prev
                    r.success(mapOf("ok" to ok, "err" to err))
                }
            }
            "fetchIcon" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                val d = call.argument<String>("domain") ?: ""
                Thread {
                    val res: Map<String, Any?> = try {
                        mapOf("ok" to true, "png" to IconFetch.fetch(d))
                    } catch (e: IconFetch.Fail) {
                        mapOf("ok" to false, "err" to e.code)
                    } catch (e: Throwable) {
                        mapOf("ok" to false, "err" to "net")
                    }
                    runOnUiThread { r.success(res) }
                }.start()
            }
            "scan" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                external = true
                pendingScan = r
                startActivityForResult(
                    Intent(this, ScannerActivity::class.java)
                        .putExtra("hint", call.argument<String>("hint") ?: "")
                        .putExtra("close", call.argument<String>("close") ?: ""),
                    13
                )
            }
            "setLock" -> {
                val target = call.argument<String>("mode")
                val prev = mode()
                val np = (call.argument<String>("newPw") ?: "").toCharArray()
                if (!open || vaultError || target == null || target == prev || target !in setOf("none", "device", "password")) { np.fill('0'); r.success(mapOf("ok" to false, "err" to "invalid")); return }
                if (target == "password" && np.size < PwVault.MIN_LENGTH) { np.fill('0'); r.success(mapOf("ok" to false, "err" to "pw_short")); return }
                if (target == "device" && !gate.secure()) { r.success(mapOf("ok" to false, "err" to "nolock")); return }
                val authed: ((Boolean) -> Unit) -> Unit = { cb ->
                    if (prev == "password") {
                        val p = (call.argument<String>("appPw") ?: "").toCharArray()
                        Thread {
                            val good = p.isNotEmpty() && pw.matches(p)
                            p.fill('0')
                            runOnUiThread {
                                if (!good) { gate.lastError = "badpw"; cb(false) }
                                else if (target == "device") gate.prompt(title, true, cb) else cb(true)
                            }
                        }.start()
                    } else if (target == "device" || prev == "device") gate.prompt(title, true, cb)
                    else cb(true)
                }
                authed { ok ->
                    if (!ok) { np.fill('0'); r.success(mapOf("ok" to false, "err" to (gate.lastError ?: "canceled"))); return@authed }
                    val snap = accounts
                    val at = epoch
                    Thread {
                        stateLock.lock()
                        val err = try {
                            if (at != epoch) throw IllegalStateException("wiped")
                            if (target == "password") {
                                pw.create(np, snap)
                                if (!prefs().edit().putString("lock", target).commit()) throw IllegalStateException("pref")
                                File(filesDir, "vault.bin").delete()
                                vault.dropKey(true); vault.dropKey(false)
                            } else {
                                vault.auth = target == "device"
                                vault.save(snap)
                                if (!prefs().edit().putString("lock", target).commit()) throw IllegalStateException("pref")
                                vault.dropKey(target != "device")
                                pw.delete()
                            }
                            null
                        } catch (e: Exception) {
                            vault.auth = prev == "device"
                            if (prefs().getString("lock", "device") != target) "save:" + e.javaClass.simpleName else null
                        }
 
                        stateLock.unlock()
                        np.fill('0')
                        runOnUiThread { r.success(mapOf("ok" to (err == null), "err" to err)) }
                    }.start()
                }
            }
            "chooseNone" -> {
                if (vault.exists() || pw.exists() || mode() != "device") { r.success(false); return }
                prefs().edit().putString("lock", "none").commit()
                vault.auth = false
                r.success(true)
            }
            "changePw" -> {
                val np = (call.argument<String>("newPw") ?: "").toCharArray()
                if (!open || !pwMode() || vaultError || np.size < PwVault.MIN_LENGTH) { np.fill('0'); r.success(mapOf("ok" to false, "err" to (if (np.size < PwVault.MIN_LENGTH) "pw_short" else "invalid"))); return }
                sens(title, call, true) { ok ->
                    if (!ok) { np.fill('0'); r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val snap = accounts
                    val at = epoch
                    Thread {
                        stateLock.lock()
                        val err = try {
                            if (at != epoch) "save" else { pw.create(np, snap); null }
                        } catch (e: Exception) { "save" } finally { stateLock.unlock() }
                        np.fill('0')
                        runOnUiThread { r.success(mapOf("ok" to (err == null), "err" to err)) }
                    }.start()
                }
            }
            else -> r.notImplemented()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        external = false
        if (requestCode == Gate.REQUEST_CODE) { gate.onCredentialResult(resultCode); return }
        if (requestCode == 13) {
            val cb = pendingScan
            pendingScan = null
            val t = data?.getStringExtra("text")
            if (resultCode == RESULT_OK && t != null) cb?.success(mapOf("ok" to true, "text" to t))
            else cb?.success(mapOf("ok" to false, "err" to (if (data?.getStringExtra("err") == "cancel" || data == null) "cancel" else "scanner")))
            return
        }
        val uri = data?.data
        if (requestCode == 11) {
            val bytes = pendingExport
            pendingExport = null
            var ok = false
            if (resultCode == RESULT_OK && uri != null && bytes != null) {
                ok = try { contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes) }; true } catch (e: Exception) { false }
            }
            bytes?.fill(0)
            ch.invokeMethod("exported", if (resultCode != RESULT_OK) "cancel" else ok)
        } else if (requestCode == 12) {
            if (resultCode != RESULT_OK || uri == null) return
            val max = 2_000_000
            val bytes = try { contentResolver.openInputStream(uri)?.use { readCapped(it, max + 1) } } catch (e: Exception) { null }
            if (bytes == null || bytes.isEmpty() || bytes.size > max) ch.invokeMethod("picked", if (bytes != null && bytes.size > max) "big" else "bad")
            else { pendingImport = bytes; ch.invokeMethod("picked", "ok") }
        }
    }

    private fun readCapped(i: java.io.InputStream, cap: Int): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        val buf = ByteArray(8192)
        while (out.size() < cap) {
            val n = i.read(buf, 0, minOf(buf.size, cap - out.size()))
            if (n < 0) break
            out.write(buf, 0, n)
        }
        return out.toByteArray()
    }
}
