package com.ryovx.auth

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button

class RyovxA11y : AccessibilityService() {
    private val ui = Handler(Looper.getMainLooper())
    private var chip: Button? = null
    private var chipPkg: String? = null
    private var chipId: String? = null
    private val hideChip = Runnable { removeChip() }

    override fun onServiceConnected() {
        super.onServiceConnected()
        A11yBridge.service = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_VIEW_FOCUSED) return
        val pkg = event.packageName?.toString()
        if (pkg == null || pkg == packageName) { removeChip(); return }
        val node = event.source
        if (node == null) { removeChip(); return }
        try {
            val otp = AutofillMatch.looksOtp(emptyList(), node.viewIdResourceName?.substringAfterLast('/'), if (android.os.Build.VERSION.SDK_INT >= 26) node.hintText?.toString() else null, node.contentDescription?.toString(), node.isPassword)
            if (!A11yPolicy.candidate(pkg, packageName, node.viewIdResourceName, node.isEditable, node.isPassword, otp)) { removeChip(); return }
            if (!java.io.File(filesDir, "vault.bin").exists() && !java.io.File(filesDir, "vault.pw").exists()) { removeChip(); return }
            if (A11yBridge.pending()) { deliverSoon(); return }
            showChip(pkg, node.viewIdResourceName)
        } finally {
            @Suppress("DEPRECATION")
            node.recycle()
        }
    }

    private fun showChip(pkg: String, id: String?) {
        removeChip()
        chipPkg = pkg; chipId = id
        val lang = getSharedPreferences("ryovx_prefs", MODE_PRIVATE).getString("lang", "system")
        val b = Button(this).apply {
            text = AutofillText.get(lang, AutofillText.PROMPT)
            isAllCaps = false
            setOnClickListener { open() }
        }
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT, WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_SECURE,
            PixelFormat.TRANSLUCENT,
        )
        lp.gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
        lp.y = (96 * resources.displayMetrics.density).toInt()
        try {
            getSystemService(WindowManager::class.java).addView(b, lp)
            chip = b
            ui.postDelayed(hideChip, 15_000L)
        } catch (e: Exception) { chip = null }
    }

    private fun removeChip() {
        ui.removeCallbacks(hideChip)
        val b = chip ?: return
        chip = null
        try { getSystemService(WindowManager::class.java).removeView(b) } catch (e: Exception) {}
    }

    private fun open() {
        val p = chipPkg ?: return
        val i = Intent(this, AutofillAuthActivity::class.java)
            .putExtra(AutofillAuthActivity.X_PKG, p)
            .putExtra(AutofillAuthActivity.X_VIEW, chipId)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        removeChip()
        try { startActivity(i) } catch (e: Exception) {}
    }

    fun deliverSoon() {
        for (d in longArrayOf(400, 900, 1800, 3500)) ui.postDelayed({ tryDeliver() }, d)
    }

    private fun tryDeliver() {
        if (!A11yBridge.pending()) return
        val root = rootInActiveWindow ?: return
        try {
            val f = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT) ?: return
            try {
                if (!f.isEditable || f.isPassword) return
                val code = A11yBridge.take(f.packageName?.toString(), f.viewIdResourceName) ?: return
                val args = Bundle()
                args.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, code)
                f.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
            } finally {
                @Suppress("DEPRECATION")
                f.recycle()
            }
        } finally {
            @Suppress("DEPRECATION")
            root.recycle()
        }
    }

    override fun onInterrupt() { removeChip() }

    override fun onUnbind(intent: Intent?): Boolean {
        removeChip()
        A11yBridge.clear()
        if (A11yBridge.service === this) A11yBridge.service = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        removeChip()
        ui.removeCallbacksAndMessages(null)
        A11yBridge.clear()
        if (A11yBridge.service === this) A11yBridge.service = null
        super.onDestroy()
    }
}
