package com.ryovx.auth

import android.content.SharedPreferences

interface LockStore {
    fun getInt(k: String): Int
    fun getLong(k: String): Long
    fun put(k: String, i: Int, l: Long)
}

class PrefLockStore(private val p: SharedPreferences) : LockStore {
    override fun getInt(k: String) = p.getInt(k, 0)
    override fun getLong(k: String) = p.getLong(k, 0L)
    override fun put(k: String, i: Int, l: Long) { p.edit().putInt("pw_fails", i).putLong("pw_locked_until", l).commit() }
}

class PwLockout(private val s: LockStore, private val clock: () -> Long = System::currentTimeMillis) {
    val until: Long get() = s.getLong("pw_locked_until")
    val fails: Int get() = s.getInt("pw_fails")

    fun waitMs(): Long = maxOf(0L, until - clock())
    fun waitSeconds(): Long = (waitMs() + 999) / 1000
    fun blocked(): Boolean = clock() < until

    fun fail() {
        val f = fails + 1
        val u = if (f >= 5) clock() + minOf(900_000L, 30_000L shl minOf(f - 5, 5)) else until
        s.put("", f, u)
    }

    fun ok() = s.put("", 0, 0L)
}
