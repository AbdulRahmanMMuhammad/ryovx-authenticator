package com.ryovx.auth

import io.flutter.plugin.common.MethodChannel
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SerialQueueTest {
    private class FakeTimer : Timer {
        val pending = mutableListOf<Runnable>()
        override fun after(ms: Long, r: Runnable) { pending.add(r) }
        override fun cancel(r: Runnable) { pending.remove(r) }
    }

    private class Rec : MethodChannel.Result {
        val got = mutableListOf<Any?>()
        override fun success(result: Any?) { got.add(result) }
        override fun error(code: String, message: String?, details: Any?) { got.add(code) }
        override fun notImplemented() { got.add("ni") }
    }

    @Test fun runsJobsInOrder() {
        val t = FakeTimer()
        val q = SerialQueue(t, 1000)
        val order = mutableListOf<Int>()
        val held = mutableListOf<MethodChannel.Result>()
        val r1 = Rec(); val r2 = Rec()
        q.add(r1) { order.add(1); held.add(it) }
        q.add(r2) { order.add(2); it.success("b") }
        assertEquals(listOf(1), order)
        held[0].success("a")
        assertEquals(listOf(1, 2), order)
        assertEquals(listOf<Any?>("a"), r1.got)
        assertEquals(listOf<Any?>("b"), r2.got)
        assertFalse(q.busy())
    }

    @Test fun throwingJobDoesNotWedge() {
        val q = SerialQueue(FakeTimer(), 1000)
        val r1 = Rec(); val r2 = Rec()
        q.add(r1) { throw IllegalStateException("x") }
        q.add(r2) { it.success("ok") }
        assertEquals(1, r1.got.size)
        assertEquals(listOf<Any?>("ok"), r2.got)
        assertFalse(q.busy())
    }

    @Test fun watchdogFailsStuckJobAndContinues() {
        val t = FakeTimer()
        val q = SerialQueue(t, 1000)
        val held = mutableListOf<MethodChannel.Result>()
        val r1 = Rec(); val r2 = Rec()
        q.add(r1) { held.add(it) }
        q.add(r2) { it.success("next") }
        assertTrue(q.busy())
        assertTrue(r2.got.isEmpty())
        t.pending.toList().forEach { it.run() }
        assertEquals(1, r1.got.size)
        assertEquals(listOf<Any?>("next"), r2.got)
        held[0].success("late")
        assertEquals(1, r1.got.size)
        assertFalse(q.busy())
    }
}
