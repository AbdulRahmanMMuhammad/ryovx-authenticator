package com.ryovx.auth

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class AutofillAuthActivity : Activity() {
    private var accounts: List<Account> = emptyList()
    private var viewId: String? = null
    private var reqPkg: String = ""
    private var tokens: Set<String> = emptySet()
    private var lang: String? = "system"
    private lateinit var gate: Gate
    private val ui = android.os.Handler(android.os.Looper.getMainLooper())
    private var done = false

    private fun t(i: Int) = AutofillText.get(lang, i)
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        val p = getSharedPreferences("ryovx_prefs", MODE_PRIVATE)
        lang = p.getString("lang", "system")
        viewId = intent.getStringExtra(X_VIEW)
        reqPkg = intent.getStringExtra(X_PKG) ?: ""
        tokens = AutofillMatch.tokens(intent.getStringExtra(X_PKG), null)
        gate = Gate(this)
        if (reqPkg.isEmpty() || !A11yBridge.hasService()) { finishCancel(); return }
        if (savedInstanceState != null) { finishCancel(); return }
        when (p.getString("lock", "device")) {
            "none" -> load { Vault(applicationContext, false).load(false) }
            "password" -> askPassword()
            else -> {
                if (!gate.secure()) { toast(AutofillText.FAIL); return }
                gate.prompt(t(AutofillText.UNLOCK), false) { ok ->
                    if (!ok) finishCancel() else load { Vault(applicationContext, true).load(false) }
                }
            }
        }
    }

    @Deprecated("legacy")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == Gate.REQUEST_CODE) gate.onCredentialResult(resultCode)
    }

    private fun toast(i: Int) {
        val v = TextView(this)
        v.text = t(i); v.textSize = 17f; v.setPadding(dp(24), dp(24), dp(24), dp(24))
        val b = Button(this).apply { text = t(AutofillText.CANCEL); setOnClickListener { finishCancel() } }
        setContentView(LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; addView(v); addView(b) })
    }

    private val lockout by lazy { PwLockout(PrefLockStore(getSharedPreferences("ryovx_prefs", MODE_PRIVATE))) }
    private fun requester(): String = intent.getStringExtra(X_PKG) ?: ""
    private fun lockedText() = t(AutofillText.LOCKED).replace("{n}", lockout.waitSeconds().toString())

    private fun askPassword() {
        val box = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(24), dp(24), dp(24), dp(24)) }
        val title = TextView(this).apply { text = t(AutofillText.PASSWORD) + "\n" + t(AutofillText.INTO) + " " + requester(); textSize = 18f }
        val edit = EditText(this).apply {
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
        }
        val msg = TextView(this).apply { textSize = 14f }
        val ok = Button(this).apply { text = t(AutofillText.UNLOCK) }
        lateinit var tick: Runnable
        tick = Runnable {
            if (done) return@Runnable
            if (lockout.blocked()) {
                msg.text = lockedText()
                ok.isEnabled = false
                ui.postDelayed(tick, 1000)
            } else if (!ok.isEnabled) {
                msg.text = ""
                ok.isEnabled = true
            }
        }
        if (lockout.blocked()) ui.post(tick)
        val cancel = Button(this).apply { text = t(AutofillText.CANCEL); setOnClickListener { finishCancel() } }
        ok.setOnClickListener {
            val src = edit.text
            val chars = CharArray(src.length) { src[it] }
            edit.text.clear()
            if (lockout.blocked()) { chars.fill('0'); ui.post(tick); return@setOnClickListener }
            if (chars.isEmpty()) return@setOnClickListener
            ok.isEnabled = false
            Thread {
                val pv = PwVault(applicationContext)
                val l = pv.open(chars, false)
                chars.fill('0')
                pv.close()
                ui.post {
                    if (done) { l?.forEach { it.secret.fill(0) }; return@post }
                    if (l != null) { lockout.ok(); show(l); return@post }
                    lockout.fail()
                    if (lockout.blocked()) { msg.text = t(AutofillText.WRONG) + " " + lockedText(); ui.postDelayed(tick, 1000); return@post }
                    msg.text = t(AutofillText.WRONG)
                    ok.isEnabled = true
                }
            }.start()
        }
        box.addView(title); box.addView(edit); box.addView(msg); box.addView(ok); box.addView(cancel)
        setContentView(box)
    }

    private fun load(work: () -> List<Account>) {
        Thread {
            val l = try { work() } catch (e: Throwable) { null }
            ui.post {
                if (done) { l?.forEach { it.secret.fill(0) }; return@post }
                if (l == null) toast(AutofillText.FAIL) else show(l)
            }
        }.start()
    }

    private fun show(l: List<Account>) {
        accounts = l
        val (match, other) = AutofillMatch.order(l, tokens)
        if (match.isEmpty() && other.isEmpty()) { toast(AutofillText.NONE); return }
        val box = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(16), dp(16), dp(16), dp(16)) }
        box.addView(TextView(this).apply { text = t(AutofillText.CHOOSE); textSize = 18f; setPadding(0, 0, 0, dp(4)) })
        box.addView(TextView(this).apply { text = t(AutofillText.INTO) + " " + requester(); textSize = 15f; setPadding(0, 0, 0, dp(8)) })
        fun section(label: String, list: List<Account>) {
            if (list.isEmpty()) return
            box.addView(TextView(this).apply { text = label; textSize = 13f; setPadding(0, dp(10), 0, dp(4)) })
            for (a in list) box.addView(Button(this).apply {
                text = if (a.issuer.isBlank()) a.name else a.issuer + "\n" + a.name
                isAllCaps = false
                gravity = Gravity.START or Gravity.CENTER_VERTICAL
                minimumHeight = dp(56)
                setOnClickListener { fill(a) }
            })
        }
        section(t(AutofillText.SUGGESTED), match)
        section(t(AutofillText.OTHER), other)
        box.addView(Button(this).apply { text = t(AutofillText.CANCEL); setOnClickListener { finishCancel() } })
        setContentView(ScrollView(this).apply { addView(box) })
    }

    private fun fill(a: Account) {
        if (done) return
        val code = try { a.code(System.currentTimeMillis()) } catch (e: Exception) { null }
        if (code == null) { finishCancel(); return }
        A11yBridge.offer(code, reqPkg, viewId)
        setResult(RESULT_OK)
        finishDone()
    }

    private fun finishCancel() {
        setResult(RESULT_CANCELED)
        finishDone()
    }

    private fun finishDone() {
        done = true
        wipeLocal()
        finish()
    }

    private fun wipeLocal() {
        for (a in accounts) a.secret.fill(0)
        accounts = emptyList()
    }

    override fun onStop() {
        super.onStop()
        if (!isFinishing && !gate.inCredential) finishCancel()
    }

    override fun onDestroy() {
        done = true
        ui.removeCallbacksAndMessages(null)
        wipeLocal()
        super.onDestroy()
    }

    companion object {
        const val X_VIEW = "ryovx.autofill.view"
        const val X_PKG = "ryovx.autofill.pkg"
    }
}
