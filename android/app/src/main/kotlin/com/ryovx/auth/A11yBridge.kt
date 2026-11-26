package com.ryovx.auth

import android.os.SystemClock

object A11yBridge {
    @Volatile var service: RyovxA11y? = null
    private val lock = Any()
    private var code: String? = null
    private var pkg: String = ""
    private var viewId: String? = null
    private var at = -1L

    fun offer(c: String, p: String, id: String?) {
        synchronized(lock) { code = c; pkg = p; viewId = id; at = SystemClock.elapsedRealtime() }
        service?.deliverSoon()
    }

    fun take(curPkg: String?, curId: String?): String? = synchronized(lock) {
        val c = code ?: return null
        if (!A11yPolicy.fresh(SystemClock.elapsedRealtime(), at)) { clear(); return null }
        if (!A11yPolicy.sameField(curPkg, curId, pkg, viewId)) return null
        clear()
        c
    }

    fun hasService(): Boolean = service != null

    fun pending(): Boolean = synchronized(lock) { code != null && A11yPolicy.fresh(SystemClock.elapsedRealtime(), at) }

    fun clear() = synchronized(lock) { code = null; pkg = ""; viewId = null; at = -1L }
}
