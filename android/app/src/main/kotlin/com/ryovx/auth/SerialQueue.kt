package com.ryovx.auth

import io.flutter.plugin.common.MethodChannel

interface Timer {
    fun after(ms: Long, r: Runnable)
    fun cancel(r: Runnable)
}

class SerialQueue(private val timer: Timer, private val limitMs: Long) {
    private class Job(val r: MethodChannel.Result, val run: (MethodChannel.Result) -> Unit)

    private val queue = ArrayDeque<Job>()
    private var running = false
    private var gen = 0

    fun add(r: MethodChannel.Result, run: (MethodChannel.Result) -> Unit) {
        queue.addLast(Job(r, run))
        pump()
    }

    fun busy() = running

    private fun pump() {
        if (running) return
        val j = queue.removeFirstOrNull() ?: return
        running = true
        val g = ++gen
        var dog: Runnable? = null
        val res = once(j.r) {
            dog?.let { timer.cancel(it) }
            if (gen == g) { running = false; pump() }
        }
        val d = Runnable { if (gen == g && running) res.success(mapOf("ok" to false, "err" to "timeout")) }
        dog = d
        timer.after(limitMs, d)
        try { j.run(res) } catch (e: Throwable) { res.success(mapOf("ok" to false, "err" to "save")) }
    }

    private fun once(r: MethodChannel.Result, fin: () -> Unit) = object : MethodChannel.Result {
        private var done = false
        private fun end() { if (!done) { done = true; fin() } }
        override fun success(result: Any?) { if (!done) { r.success(result); end() } }
        override fun error(code: String, message: String?, details: Any?) { if (!done) { r.error(code, message, details); end() } }
        override fun notImplemented() { if (!done) { r.notImplemented(); end() } }
    }
}
