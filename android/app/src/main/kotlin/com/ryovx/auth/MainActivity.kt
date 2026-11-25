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
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var vault: Vault
    private lateinit var gate: Gate
    private lateinit var pw: PwVault
    private var external = false
    private var fails: Int
        get() = prefs().getInt("pw_fails", 0)
        set(v) { prefs().edit().putInt("pw_fails", v).apply() }
    private var lockedUntil: Long
        get() = prefs().getLong("pw_locked_until", 0L)
        set(v) { prefs().edit().putLong("pw_locked_until", v).apply() }
    private val lockHandler = Handler(Looper.getMainLooper())
    private val externalLock = Runnable {
        if (external) {
            external = false
            wipe()
            if (::ch.isInitialized) ch.invokeMethod("locked", null)
        }
    }
    private lateinit var ch: MethodChannel
    private var accounts: List<Account> = emptyList()
    private var open = false
    private var vaultError = false
    private var pendingExport: ByteArray? = null
    private var pendingImport: ByteArray? = null
    private var pendingScan: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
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
        for (a in accounts) a.secret.fill(0)
        accounts = emptyList(); open = false
        Codec.services = ""
        pw.close()
    }

    override fun onStart() {
        super.onStart()
        lockHandler.removeCallbacks(externalLock)
    }

    override fun onStop() {
        super.onStop()
        if (external) {
            lockHandler.removeCallbacks(externalLock)
            lockHandler.postDelayed(externalLock, 180_000L)
            return
        }
        wipe()
        if (::ch.isInitialized) ch.invokeMethod("locked", null)
    }

    private fun persist(list: List<Account>, title: String, done: (Boolean, String?) -> Unit) {
        if (vaultError) { done(false, "vault"); return }
        if (pwMode()) {
            try { pw.save(list); accounts = list; done(true, null) } catch (e: Exception) { done(false, "save") }
            return
        }
        try {
            vault.save(list); accounts = list; done(true, null)
        } catch (e: UserNotAuthenticatedException) {
            gate.prompt(title, false) { ok ->
                if (!ok) done(false, gate.lastError ?: "auth")
                else try { vault.save(list); accounts = list; done(true, null) } catch (e: Exception) { done(false, "save") }
            }
        } catch (e: Exception) { done(false, "save") }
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

    private fun pick(ids: List<String>?): List<Account> =
        if (ids == null || ids.isEmpty()) accounts else accounts.filter { it.id in ids }

    private fun wipeStorage(): String {
        val next = LockPolicy.afterWipe(mode())
        vault.reset(); pw.delete()
        prefs().edit().putString("lock", next).commit()
        vault.auth = LockPolicy.authFor(next)
        accounts = emptyList(); vaultError = false
        return next
    }

    private fun loadVault(r: MethodChannel.Result) {
        try {
            accounts = vault.load(); vaultError = false; open = true
            val recovered = if (vault.auth) "device" else "none"
            if (mode() != "password" && mode() != recovered) prefs().edit().putString("lock", recovered).commit()
            r.success(mapOf("ok" to true, "vaultError" to false))
        } catch (e: UserNotAuthenticatedException) {
            r.success(mapOf("ok" to false, "err" to "auth"))
        } catch (e: Exception) {
            accounts = emptyList(); vaultError = true; open = true
            r.success(mapOf("ok" to true, "vaultError" to true))
        }
    }

    private fun merge(add: List<Account>): List<Account> =
        accounts + add.filter { n -> accounts.none { it.sameKeyAs(n) } }

    private fun handle(call: MethodCall, r: MethodChannel.Result) {
        val title = call.argument<String>("title") ?: ""
        when (call.method) {
            "status" -> r.success(mapOf("secure" to (pwMode() || noLock() || gate.secure()), "open" to open, "vaultError" to vaultError,
                "mode" to mode(), "wait" to (maxOf(0L, lockedUntil - System.currentTimeMillis() + 999) / 1000)))
            "unlock" -> {
                if (pwMode()) {
                    val now = System.currentTimeMillis()
                    if (now < lockedUntil) { r.success(mapOf("ok" to false, "err" to "wait", "wait" to ((lockedUntil - now + 999) / 1000))); return }
                    if (!pw.exists()) { accounts = emptyList(); vaultError = true; open = true; r.success(mapOf("ok" to true, "vaultError" to true)); return }
                    val chars = (call.argument<String>("pw") ?: "").toCharArray()
                    Thread {
                        val l = pw.open(chars)
                        chars.fill('0')
                        runOnUiThread {
                            if (l == null) {
                                fails += 1
                                if (fails >= 5) lockedUntil = System.currentTimeMillis() + minOf(900_000L, 30_000L shl minOf(fails - 5, 5))
                                r.success(mapOf("ok" to false, "err" to "badpw", "wait" to (maxOf(0L, lockedUntil - System.currentTimeMillis() + 999) / 1000)))
                            } else {
                                fails = 0; lockedUntil = 0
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
            "list" -> r.success(accounts.map { mapOf("id" to it.id, "issuer" to it.issuer, "name" to it.name, "type" to it.type, "tags" to it.tags) })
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
                a.issuer = issuer
                a.name = name
                persist(accounts, title) { ok, err ->
                    if (!ok) { a.issuer = bi; a.name = bn }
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
                val sel = pick(call.argument<List<String>>("ids"))
                if (!open || sel.isEmpty() || pw.length < 10) { r.success(mapOf("ok" to false, "err" to "invalid")); return }
                sens(title, call, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val plain = try { Codec.toJson(sel) } catch (e: Exception) { null }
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
            "resetVault" -> r.success(mapOf("ok" to true, "mode" to wipeStorage()))
            "eraseAll" -> {
                if (!open) { r.success(mapOf("ok" to false, "err" to "locked")); return }
                sens(title, call, true) { ok ->
                    if (!ok) r.success(mapOf("ok" to false, "err" to gate.lastError))
                    else {
                        r.success(mapOf("ok" to true, "mode" to wipeStorage()))
                    }
                }
            }
            "getPrefs" -> {
                val p = prefs()
                r.success(mapOf("theme" to p.getString("theme", "system"), "lang" to p.getString("lang", "system"),
                    "lock" to p.getString("lock", "device"), "reauth" to p.getString("reauth", "on"),
                    "onboarded" to p.getString("onboarded", "no"), "tags" to p.getString("tags", ""),
                    "consent" to p.getString("consent", "no"), "view" to p.getString("view", "list"),
                    "anim" to p.getString("anim", "on"), "icons" to p.getString("icons", "on"), "svc" to p.getString("svc", "")))
            }
            "setPref" -> {
                val k = call.argument<String>("key") ?: ""
                if (k !in setOf("theme", "lang", "reauth", "onboarded", "tags", "consent", "view", "icons", "svc", "anim")) { r.success(false); return }
                prefs().edit().putString(k, call.argument<String>("value")).apply()
                r.success(true)
            }
            "interopExport" -> {
                val sel = pick(call.argument<List<String>>("ids"))
                if (!open || sel.isEmpty()) { r.success(mapOf("ok" to false, "err" to "none")); return }
                sens(title, call, false) { ok ->
                    if (!ok) { r.success(mapOf("ok" to false, "err" to gate.lastError)); return@sens }
                    val e = Migration.encode(sel)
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
                    Thread {
                        val err = try {
                            if (target == "password") {
                                pw.create(np, accounts)
                                if (!prefs().edit().putString("lock", target).commit()) throw IllegalStateException("pref")
                                File(filesDir, "vault.bin").delete()
                                vault.dropKey(true); vault.dropKey(false)
                            } else {
                                vault.auth = target == "device"
                                vault.save(accounts)
                                if (!prefs().edit().putString("lock", target).commit()) throw IllegalStateException("pref")
                                vault.dropKey(target != "device")
                                pw.delete()
                            }
                            null
                        } catch (e: Exception) {
                            vault.auth = prev == "device"
                            if (prefs().getString("lock", "device") != target) "save:" + e.javaClass.simpleName else null
                        }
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
                    Thread {
                        val err = try { pw.create(np, accounts); null } catch (e: Exception) { "save" }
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
